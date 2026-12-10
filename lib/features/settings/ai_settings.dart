import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/llm/llm.dart';

/// Provider, model, API key and consent. Used in onboarding and Settings.
class AiSettingsForm extends ConsumerStatefulWidget {
  const AiSettingsForm({super.key});
  @override
  ConsumerState<AiSettingsForm> createState() => _AiSettingsFormState();
}

class _AiSettingsFormState extends ConsumerState<AiSettingsForm> {
  final _key = TextEditingController();
  bool _hasKey = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  Future<void> _loadKey() async {
    final p = ref.read(settingsProvider).provider;
    final k = await ref.read(settingsStoreProvider).apiKey(p);
    if (!mounted) return;
    setState(() {
      _hasKey = k != null && k.isNotEmpty;
      _key.text = '';
    });
  }

  Future<void> _saveKey() async {
    final p = ref.read(settingsProvider).provider;
    await ref.read(settingsStoreProvider).setApiKey(p, _key.text);
    await _loadKey();
    if (mounted) FocusScope.of(context).unfocus();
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
          obscureText: _obscure,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: context.l10n.apiKeyLabel(p.companyName),
            hintText: _hasKey ? context.l10n.keySavedHint : p.keyHint,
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
              _hasKey ? Icons.check_circle_outline : Icons.info_outline,
              size: 18,
              color: _hasKey ? Samipe.green700 : Samipe.coral700,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _hasKey ? context.l10n.keySavedDevice : context.l10n.keyStaysDevice,
                style: const TextStyle(color: Samipe.muted, fontSize: 13),
              ),
            ),
            TextButton(onPressed: _saveKey, child: Text(context.l10n.saveKey)),
          ],
        ),
        if (_hasKey)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () async {
                await ref.read(settingsStoreProvider).setApiKey(p, null);
                await _loadKey();
              },
              child: Text(context.l10n.removeKey),
            ),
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
