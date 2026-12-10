import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/collab_service.dart';
import '../../widgets/common.dart';

class SharingScreen extends ConsumerWidget {
  const SharingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(collabProvider) == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sharing')),
        body: EmptyState(
          title: 'Sign in to share',
          body: 'Inviting people to add receipts needs an account. '
              'Your receipts on this phone stay as they are.',
          action: Env.hasSupabase
              ? FilledButton(
                  onPressed: () => ref.read(localModeProvider.notifier).set(false),
                  child: const Text('Sign in'),
                )
              : null,
        ),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Sharing'),
          bottom: const TabBar(
            labelColor: Samipe.green700,
            indicatorColor: Samipe.green700,
            tabs: [Tab(text: 'Review'), Tab(text: 'People'), Tab(text: 'Shared with me')],
          ),
        ),
        body: const TabBarView(children: [_ReviewTab(), _PeopleTab(), _SharedWithMeTab()]),
      ),
    );
  }
}

class _ReviewTab extends ConsumerStatefulWidget {
  const _ReviewTab();
  @override
  ConsumerState<_ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends ConsumerState<_ReviewTab> {
  bool _syncing = false;

  Future<void> _sync() async {
    final sync = ref.read(syncProvider);
    if (sync == null) return;
    setState(() => _syncing = true);
    final r = await sync.importPending();
    if (!mounted) return;
    setState(() => _syncing = false);
    ref.invalidate(submissionsProvider);
    if (r.lastError != null) {
      showSnack(context, r.lastError!);
    } else if (r.imported > 0) {
      showSnack(context, 'Read ${r.imported} new receipt${r.imported == 1 ? '' : 's'}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final subs = ref.watch(submissionsProvider);
    final local = {
      for (final r in ref.watch(allReceiptsProvider).value ?? const [])
        if (r.submissionId != null) r.submissionId!: r,
    };
    return RefreshIndicator(
      onRefresh: _sync,
      child: subs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(children: [EmptyState(title: "Couldn't load", body: '$e')]),
        data: (list) => list.isEmpty
            ? ListView(children: const [
                EmptyState(
                  title: 'No shared receipts yet',
                  body: 'When people you invite add receipts, they appear here. '
                      'Accepted ones are read with your API key and added to your totals.',
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 32),
                itemCount: list.length + 1,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return ListTile(
                      title: const Text('Pull down to fetch new receipts.'),
                      trailing: _syncing
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : IconButton(icon: const Icon(Icons.sync), onPressed: _sync),
                    );
                  }
                  final s = list[i - 1];
                  final r = local[s.id];
                  final accepted = s.status == 'accepted';
                  return ListTile(
                    onTap: r == null ? null : () => context.push('/receipt/${r.id}'),
                    title: Text(r?.merchant.isNotEmpty == true ? r!.merchant : s.uploaderEmail),
                    subtitle: Wrap(spacing: 6, runSpacing: 4, children: [
                      Text(DateFormat.MMMd().add_jm().format(s.createdAt.toLocal()),
                          style: Samipe.data(size: 11, color: Samipe.subtle)),
                      if (r != null) Text('· ${s.uploaderEmail}', style: const TextStyle(fontSize: 12)),
                      StatusPill(accepted ? 'Accepted' : 'Rejected',
                          tone: accepted ? PillTone.approved : PillTone.conflict),
                      if (accepted && r == null)
                        const StatusPill('Waiting to read', tone: PillTone.clarification),
                      if (r?.duplicateOfId != null)
                        const StatusPill('Possible duplicate', tone: PillTone.awaiting),
                    ]),
                    trailing: TextButton(
                      onPressed: () async {
                        try {
                          await ref.read(syncProvider)!.decide(s, accept: !accepted);
                          ref.invalidate(submissionsProvider);
                        } catch (e) {
                          if (context.mounted) showSnack(context, '$e');
                        }
                      },
                      child: Text(accepted ? 'Reject' : 'Accept'),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _PeopleTab extends ConsumerWidget {
  const _PeopleTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(membersProvider);
    final collab = ref.read(collabProvider)!;

    Future<void> invite() async {
      final c = TextEditingController();
      final email = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Invite someone'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("They'll get an email with a link to the app. Once they sign in "
                'with this address, they can add receipts to your account.'),
            const SizedBox(height: 12),
            TextField(
              controller: c,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Send invite')),
          ],
        ),
      );
      if (email == null || email.isEmpty) return;
      try {
        await collab.invite(email);
        ref.invalidate(membersProvider);
        if (context.mounted) showSnack(context, 'Invite sent to $email.');
      } catch (e) {
        if (context.mounted) showSnack(context, "Couldn't send the invite. $e");
      }
    }

    return members.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(title: "Couldn't load", body: '$e'),
      data: (list) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: invite,
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Invite someone'),
          ),
          const SizedBox(height: 8),
          const Text(
            "Choose whether each person's receipts are accepted automatically. "
            'You can still change any single receipt later.',
            style: TextStyle(color: Samipe.muted, fontSize: 13),
          ),
          if (list.isNotEmpty)
            Section(
              title: 'People · ${list.length}',
              child: Card(
                child: Column(children: [
                  for (final m in list) _MemberTile(m: m),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({required this.m});
  final Member m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collab = ref.read(collabProvider)!;
    final autoAccept = m.defaultAction == 'accept';
    return Column(children: [
      ListTile(
        title: Text(m.email),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            StatusPill(m.status == 'active' ? 'Joined' : 'Invited',
                tone: m.status == 'active' ? PillTone.approved : PillTone.clarification),
          ]),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'revoke') {
              await collab.revoke(m.id);
              ref.invalidate(membersProvider);
            }
          },
          itemBuilder: (_) => const [PopupMenuItem(value: 'revoke', child: Text('Remove access'))],
        ),
      ),
      SwitchListTile(
        dense: true,
        title: const Text('Accept their receipts automatically'),
        subtitle: Text(autoAccept
            ? 'New receipts count towards your totals.'
            : 'New receipts are rejected until you accept them.'),
        value: autoAccept,
        onChanged: (v) async {
          await collab.setDefaultAction(m.id, v ? 'accept' : 'reject');
          ref.invalidate(membersProvider);
        },
      ),
      const Divider(),
    ]);
  }
}

class _SharedWithMeTab extends ConsumerWidget {
  const _SharedWithMeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledgers = ref.watch(sharedWithMeProvider);
    final mine = ref.watch(_mySubmissionsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(sharedWithMeProvider);
        ref.invalidate(_mySubmissionsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ledgers.maybeWhen(
            data: (l) => l.isEmpty
                ? const EmptyState(
                    title: 'No invites yet',
                    body: 'When someone invites you to add receipts, '
                        'their account shows up here. Use Add receipt and pick it under "Add to".',
                  )
                : Section(
                    title: 'You can add receipts for',
                    child: Card(
                      child: Column(children: [
                        for (final x in l)
                          ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text(x.ownerEmail),
                          ),
                      ]),
                    ),
                  ),
            orElse: () => const LinearProgressIndicator(),
          ),
          mine.maybeWhen(
            data: (subs) => subs.isEmpty
                ? const SizedBox.shrink()
                : Section(
                    title: 'Sent by you',
                    child: Card(
                      child: Column(children: [
                        for (final s in subs.take(30))
                          ListTile(
                            dense: true,
                            title: Text(DateFormat.yMMMd().add_jm().format(s.createdAt.toLocal())),
                            trailing: StatusPill(s.status == 'accepted' ? 'Accepted' : 'Rejected',
                                tone: s.status == 'accepted' ? PillTone.approved : PillTone.conflict),
                          ),
                      ]),
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

final _mySubmissionsProvider = FutureProvider<List<Submission>>((ref) async {
  final c = ref.watch(collabProvider);
  return c == null ? const [] : c.mySubmissions();
});
