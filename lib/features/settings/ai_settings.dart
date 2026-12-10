import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
          segments: const [
            ButtonSegment(value: LlmProvider.anthropic, label: Text('Claude')),
            ButtonSegment(value: LlmProvider.openai, label: Text('OpenAI')),
          ],
          selected: {p},
          onSelectionChanged: (v) async {
            await notifier.setProvider(v.first);
            await _loadKey();
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _key,
          obscureText: _obscure,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: '${p.companyName} API key',
            hintText: _hasKey ? 'Saved. Paste a new key to replace it.' : (p == LlmProvider.anthropic ? 'sk-ant-…' : 'sk-…'),
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          onSubmitted: (_) => _saveKey(),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Icon(_hasKey ? Icons.check_circle_outline : Icons.info_outline,
              size: 18, color: _hasKey ? Samipe.green700 : Samipe.coral700),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _hasKey
                  ? 'Key saved on this device only.'
                  : 'Your key stays on this device, in the secure keychain.',
              style: const TextStyle(color: Samipe.muted, fontSize: 13),
            ),
          ),
          TextButton(onPressed: _saveKey, child: const Text('Save key')),
        ]),
        if (_hasKey)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () async {
                await ref.read(settingsStoreProvider).setApiKey(p, null);
                await _loadKey();
              },
              child: const Text('Remove key'),
            ),
          ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: model,
          decoration: const InputDecoration(labelText: 'Model'),
          items: [for (final m in models) DropdownMenuItem(value: m, child: Text(m))],
          onChanged: (m) => m == null ? null : notifier.setModel(p, m),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: s.aiConsent.contains(p),
          onChanged: (v) => notifier.setConsent(p, v ?? false),
          title: Text('Send receipt images to ${p.companyName} to read them'),
          subtitle: Text(
            'Each photo or PDF you add is sent to ${p.companyName} with your key, '
            'only to extract its items and totals. Nothing is sent until you allow this.',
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
      decoration: const InputDecoration(labelText: 'Base currency'),
      items: [for (final c in list) DropdownMenuItem(value: c, child: Text(c))],
      onChanged: (c) => c == null ? null : ref.read(settingsProvider.notifier).setBaseCurrency(c),
    );
  }
}
