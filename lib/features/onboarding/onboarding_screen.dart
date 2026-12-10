import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../settings/ai_settings.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            const Eyebrow('Set up', accent: true),
            const SizedBox(height: 12),
            Text('Bring your own AI key', style: Samipe.display(34)),
            const SizedBox(height: 8),
            Text(
              'Receipts are read by Claude or OpenAI using your own API key, '
              'so you only pay for what you scan. You can change this later in Settings.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Samipe.muted),
            ),
            const SizedBox(height: 24),
            const AiSettingsForm(),
            const SizedBox(height: 16),
            const CurrencyField(),
            const SizedBox(height: 8),
            const Text(
              'Totals are shown in this currency. Receipts in other currencies keep '
              'their own subtotals and are converted with hourly exchange rates.',
              style: TextStyle(color: Samipe.muted, fontSize: 13),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () async {
                await ref.read(sharedPrefsProvider).setBool('onboarded', true);
                onDone();
              },
              child: const Text('Start scanning'),
            ),
          ],
        ),
      ),
    );
  }
}
