import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/fx_service.dart';
import '../../widgets/common.dart';
import 'ai_settings.dart';
import 'backup_tiles.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(fxVersionProvider);
    final user = ref.watch(currentUserProvider);
    final fx = ref.watch(fxProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.navSettings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          Section(title: context.l10n.receiptReading, child: AiSettingsForm()),
          Section(
            title: context.l10n.money,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CurrencyField(),
                const SizedBox(height: 12),
                const LanguageField(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        fx.lastUpdated == null
                            ? context.l10n.ratesNotLoaded
                            : context.l10n.ratesUpdatedAt(DateFormat.MMMd().add_jm().format(fx.lastUpdated!)),
                        style: const TextStyle(color: Samipe.muted, fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final ok = await fx.refreshIfStale(force: true);
                        ref.read(fxVersionProvider.notifier).bump();
                        if (context.mounted) {
                          showSnack(context, ok ? context.l10n.ratesUpdated : context.l10n.errRates);
                        }
                      },
                      child: Text(context.l10n.refresh),
                    ),
                  ],
                ),
                Text(FxService.attribution, style: Samipe.data(size: 11, color: Samipe.subtle)),
              ],
            ),
          ),
          Section(
            title: context.l10n.data,
            child: Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(ref.watch(storageModeProvider) == 'cloud' ? Icons.cloud_done_outlined : Icons.smartphone),
                    title: Text(context.l10n.storage),
                    subtitle: Text(
                      ref.watch(storageModeProvider) == 'cloud' ? context.l10n.storageCloud : context.l10n.storagePhone,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/storage'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: Text(context.l10n.categories),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/categories'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.ios_share),
                    title: Text(context.l10n.exportToExcel),
                    subtitle: Text(context.l10n.exportSub),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/export'),
                  ),
                  const BackupTiles(),
                  ListTile(
                    leading: const Icon(Icons.cloud_outlined),
                    title: Text(context.l10n.cloudArchive),
                    subtitle: Text(context.l10n.cloudArchiveSub),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/archive'),
                  ),
                ],
              ),
            ),
          ),
          if (user == null && Env.hasSupabase)
            Section(
              title: context.l10n.account,
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.login),
                  title: Text(context.l10n.signInTitle),
                  subtitle: Text(context.l10n.localModeNote),
                  onTap: () async {
                    await ref.read(localModeProvider.notifier).set(false);
                    if (context.mounted) context.go('/sign-in');
                  },
                ),
              ),
            ),
          if (user != null)
            Section(
              title: context.l10n.account,
              child: Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(user.email ?? ''),
                      subtitle: Text(context.l10n.signedIn),
                    ),
                    ListTile(
                      leading: const Icon(Icons.password),
                      title: Text(context.l10n.setChangePassword),
                      subtitle: Text(context.l10n.setChangePasswordSub),
                      onTap: () => _setPassword(context, ref),
                    ),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: Text(context.l10n.signOut),
                      onTap: () async {
                        await ref.read(supabaseProvider)?.auth.signOut();
                        if (context.mounted) context.go('/sign-in');
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_forever_outlined, color: Samipe.red),
                      title: Text(context.l10n.deleteAccount, style: TextStyle(color: Samipe.red)),
                      subtitle: Text(context.l10n.deleteAccountSub),
                      onTap: () => _deleteAccount(context, ref),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _setPassword(BuildContext context, WidgetRef ref) async {
    final a = TextEditingController();
    final b = TextEditingController();
    String? error;
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(context.l10n.setPassword),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: a,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: context.l10n.newPassword,
                  helperText: context.l10n.atLeast8,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: b,
                obscureText: true,
                decoration: InputDecoration(labelText: context.l10n.typeAgain, errorText: error),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
            FilledButton(
              onPressed: () {
                if (a.text.length < 8) return set(() => error = context.l10n.errMin8);
                if (a.text != b.text) return set(() => error = context.l10n.errMismatch);
                Navigator.pop(ctx, a.text);
              },
              child: Text(context.l10n.save),
            ),
          ],
        ),
      ),
    );
    if (password == null) return;
    try {
      await ref.read(supabaseProvider)!.auth.updateUser(UserAttributes(password: password));
      if (context.mounted) showSnack(context, context.l10n.passwordSaved);
    } on AuthException catch (e) {
      if (context.mounted) showSnack(context, e.message);
    }
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.deleteAccountTitle),
        content: Text(context.l10n.deleteAccountBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Samipe.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.deleteEverything),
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

class LanguageField extends ConsumerWidget {
  const LanguageField({super.key});

  static const _names = {'en': 'English', 'es': 'Español', 'zh': '简体中文', 'ja': '日本語'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(localeProvider);
    return DropdownButtonFormField<String?>(
      initialValue: code,
      decoration: InputDecoration(labelText: context.l10n.language),
      items: [
        DropdownMenuItem(value: null, child: Text(context.l10n.systemLanguage)),
        for (final c in AppLocale.supported) DropdownMenuItem(value: c, child: Text(_names[c]!)),
      ],
      onChanged: (c) => ref.read(localeProvider.notifier).set(c),
    );
  }
}
