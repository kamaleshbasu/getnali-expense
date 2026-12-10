import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/llm/key_check.dart';
import '../../services/llm/llm.dart';

/// Provider, model, API key and consent. Used in onboarding and Settings.
class AiSettingsForm extends ConsumerStatefulWidget {
  const AiSettingsForm({super.key});
  @override
  ConsumerState<AiSettingsForm> createState() => _AiSettingsFormState();
}

class _AiSettingsFormState extends ConsumerState<AiSettingsForm> {
  final _key = TextEditingController();
  final _focus = FocusNode();
  String? _masked;
  bool _obscure = true;
  KeyCheck? _check;
  bool _checking = false;

  bool get _hasKey => _masked != null;

  @override
  void initState() {
    super.initState();
    _loadKey();
    // Save as soon as the field loses focus, so a typed key is never dropped.
    _focus.addListener(() {
      if (!_focus.hasFocus && _key.text.trim().isNotEmpty) _saveKey();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _loadKey() async {
    final p = ref.read(settingsProvider).provider;
    final k = await ref.read(settingsStoreProvider).apiKey(p);
    if (!mounted) return;
    setState(() {
      _masked = k == null || k.isEmpty ? null : maskKey(k);
      _key.text = '';
      _check = null;
    });
  }

  Future<void> _saveKey() async {
    final text = _key.text.trim();
    if (text.isEmpty) return;
    final p = ref.read(settingsProvider).provider;
    await ref.read(settingsStoreProvider).setApiKey(p, text);
    await _loadKey();
    if (mounted) FocusScope.of(context).unfocus();
    await _test();
  }

  Future<void> _test() async {
    final p = ref.read(settingsProvider).provider;
    final k = await ref.read(settingsStoreProvider).apiKey(p);
    if (k == null || k.isEmpty) return;
    setState(() => _checking = true);
    final r = await checkApiKey(p, k);
    if (mounted) {
      setState(() {
        _check = r;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final p = s.provider;
    final model = s.modelFor(p);
    final models = {...p.suggestedModels, model}.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<LlmProvider>(
          segments: [for (final p in LlmProvider.values) ButtonSegment(value: p, label: Text(p.shortLabel))],
          selected: {p},
          onSelectionChanged: (v) async {
            // Keep a key that was typed but not saved yet.
            if (_key.text.trim().isNotEmpty) await _saveKey();
            await notifier.setProvider(v.first);
            await _loadKey();
          },
        ),
        if (!p.readsPdf) ...[
          const SizedBox(height: 8),
          Text(context.l10n.deepseekNoPdf, style: const TextStyle(color: Samipe.muted, fontSize: 13)),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _key,
          focusNode: _focus,
          obscureText: _obscure,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: context.l10n.apiKeyLabel(p.companyName),
            hintText: _hasKey ? context.l10n.keySavedMasked(_masked!) : p.keyHint,
            helperText: _hasKey ? context.l10n.keySavedHint : null,
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          onSubmitted: (_) => _saveKey(),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              _check == KeyCheck.rejected || !_hasKey ? Icons.info_outline : Icons.check_circle_outline,
              size: 18,
              color: _check == KeyCheck.rejected || !_hasKey ? Samipe.coral700 : Samipe.green700,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(switch (_check) {
                KeyCheck.ok => context.l10n.keyWorks,
                KeyCheck.rejected => context.l10n.keyRejected(p.companyName),
                KeyCheck.unreachable => context.l10n.keyUnchecked,
                null => _hasKey ? context.l10n.keySavedDevice : context.l10n.keyStaysDevice,
              }, style: const TextStyle(color: Samipe.muted, fontSize: 13)),
            ),
            TextButton(onPressed: _saveKey, child: Text(context.l10n.saveKey)),
          ],
        ),
        if (_hasKey)
          Row(
            children: [
              TextButton(onPressed: _checking ? null : _test, child: Text(context.l10n.testKey)),
              TextButton(
                onPressed: () async {
                  await ref.read(settingsStoreProvider).setApiKey(p, null);
                  await _loadKey();
                },
                child: Text(context.l10n.removeKey),
              ),
              if (_checking)
                const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: model,
          decoration: InputDecoration(labelText: context.l10n.model),
          items: [for (final m in models) DropdownMenuItem(value: m, child: Text(m))],
          onChanged: (m) => m == null ? null : notifier.setModel(p, m),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: s.aiConsent.contains(p),
          onChanged: (v) => notifier.setConsent(p, v ?? false),
          title: Text(context.l10n.consentTitle(p.companyName)),
          subtitle: Text(
            context.l10n.consentBody(p.companyName),
            style: const TextStyle(color: Samipe.muted, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class CurrencyField extends ConsumerWidget {
  const CurrencyField({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final list = {...commonCurrencies, s.baseCurrency}.toList();
    return DropdownButtonFormField<String>(
      initialValue: s.baseCurrency,
      decoration: InputDecoration(labelText: context.l10n.baseCurrency),
      items: [for (final c in list) DropdownMenuItem(value: c, child: Text(c))],
      onChanged: (c) => c == null ? null : ref.read(settingsProvider.notifier).setBaseCurrency(c),
    );
  }
}
