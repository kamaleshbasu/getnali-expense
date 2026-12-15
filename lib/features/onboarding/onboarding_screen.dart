import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../settings/ai_settings.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  /// Where receipts live: chosen at set-up, changeable in Settings → Storage.
  String _storage = 'phone';

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(dbAccountProvider) != 'local';
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            Eyebrow(context.l10n.setUp, accent: true),
            const SizedBox(height: 12),
            Text(context.l10n.byoKeyTitle, style: Samipe.display(34)),
            const SizedBox(height: 8),
            Text(
              context.l10n.byoKeyIntro,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Samipe.muted),
            ),
            const SizedBox(height: 24),
            const AiSettingsForm(),
            const SizedBox(height: 16),
            const CurrencyField(),
            const SizedBox(height: 8),
            Text(context.l10n.baseCurrencyNote, style: const TextStyle(color: Samipe.muted, fontSize: 13)),
            const SizedBox(height: 24),
            Text(context.l10n.whereReceiptsLive, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Card(
              margin: EdgeInsets.zero,
              child: RadioGroup<String>(
                groupValue: _storage,
                onChanged: (v) => setState(() => _storage = v ?? 'phone'),
                child: Column(
                  children: [
                    RadioListTile<String>(
                      value: 'phone',
                      title: Text(context.l10n.storagePhone),
                      subtitle: Text(context.l10n.storagePhoneBody),
                    ),
                    RadioListTile<String>(
                      value: 'cloud',
                      enabled: signedIn,
                      title: Text(context.l10n.storageCloud),
                      subtitle: Text(
                        !signedIn
                            ? context.l10n.storageCloudSignIn
                            : Env.storePurchases
                            ? context.l10n.storageCloudBody
                            : context.l10n.storageCloudBodyPromo,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () async {
                final router = GoRouter.of(context);
                await ref.read(sharedPrefsProvider).setBool('onboarded', true);
                widget.onDone();
                // Cloud needs a plan first: open Storage to pick one.
                if (_storage == 'cloud') Future.microtask(() => router.push('/storage'));
              },
              child: Text(context.l10n.startScanning),
            ),
            const SizedBox(height: 8),
            // Never a dead end: show who is signed in and offer a way back to sign-in.
            Builder(
              builder: (context) {
                final email = ref.watch(currentUserProvider)?.email;
                return TextButton(
                  onPressed: () async {
                    await ref.read(supabaseProvider)?.auth.signOut();
                    await ref.read(localModeProvider.notifier).set(false);
                    if (context.mounted) context.go('/sign-in');
                  },
                  child: Text(
                    email == null ? context.l10n.backToSignIn : context.l10n.notYouSignOut(email),
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
