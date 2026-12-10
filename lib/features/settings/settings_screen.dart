import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/fx_service.dart';
import '../../widgets/common.dart';
import 'ai_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(fxVersionProvider);
    final user = ref.watch(currentUserProvider);
    final fx = ref.watch(fxProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          const Section(title: 'Receipt reading', child: AiSettingsForm()),
          Section(
            title: 'Money',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const CurrencyField(),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Text(
                    fx.lastUpdated == null
                        ? 'Exchange rates not loaded yet.'
                        : 'Exchange rates updated ${DateFormat.MMMd().add_jm().format(fx.lastUpdated!)}. '
                            'Checked every hour.',
                    style: const TextStyle(color: Samipe.muted, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final ok = await fx.refreshIfStale(force: true);
                    ref.read(fxVersionProvider.notifier).bump();
                    if (context.mounted) {
                      showSnack(context, ok ? 'Exchange rates updated.' : "Couldn't reach the rates service.");
                    }
                  },
                  child: const Text('Refresh'),
                ),
              ]),
              Text(FxService.attribution, style: Samipe.data(size: 11, color: Samipe.subtle)),
            ]),
          ),
          Section(
            title: 'Data',
            child: Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Categories'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/categories'),
                ),
                ListTile(
                  leading: const Icon(Icons.ios_share),
                  title: const Text('Export to Excel'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/export'),
                ),
              ]),
            ),
          ),
          if (user == null && Env.hasSupabase)
            Section(
              title: 'Account',
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.login),
                  title: const Text('Sign in'),
                  subtitle: const Text(
                      'Using the app without an account. Sign in to invite people; '
                      'your receipts on this phone are kept.'),
                  onTap: () => ref.read(localModeProvider.notifier).set(false),
                ),
              ),
            ),
          if (user != null)
            Section(
              title: 'Account',
              child: Card(
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(user.email ?? ''),
                    subtitle: const Text('Signed in'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Sign out'),
                    onTap: () => ref.read(supabaseProvider)?.auth.signOut(),
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_outlined, color: Samipe.red),
                    title: const Text('Delete account', style: TextStyle(color: Samipe.red)),
                    subtitle: const Text('Removes your account, shared data and everything on this phone.'),
                    onTap: () => _deleteAccount(context, ref),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This deletes your account, your invites, receipts shared with you, '
          'and every receipt on this phone. It cannot be undone. Export first if you want a copy.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Samipe.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(collabProvider)?.deleteAccount();
      await ref.read(repoProvider).wipe();
      await ref.read(settingsStoreProvider).wipe();
      ref.invalidate(settingsProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, '$e');
    }
  }
}
