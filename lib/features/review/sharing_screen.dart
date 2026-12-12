import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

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
        appBar: AppBar(title: Text(context.l10n.navSharing)),
        body: EmptyState(
          title: context.l10n.signInToShare,
          body: context.l10n.signInToShareBody,
          action: Env.hasSupabase
              ? FilledButton(
                  onPressed: () => ref.read(localModeProvider.notifier).set(false),
                  child: Text(context.l10n.signInTitle),
                )
              : null,
        ),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.navSharing),
          bottom: TabBar(
            labelColor: Samipe.green700,
            indicatorColor: Samipe.green700,
            tabs: [
              Tab(text: context.l10n.tabReview),
              Tab(text: context.l10n.tabPeople),
              Tab(text: context.l10n.tabSharedWithMe),
            ],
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
      showSnack(context, context.l10n.readNew(r.imported));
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
        error: (e, _) => ListView(
          children: [EmptyState(title: context.l10n.couldntLoad, body: '$e')],
        ),
        data: (list) => list.isEmpty
            ? ListView(
                children: [EmptyState(title: context.l10n.noSharedYet, body: context.l10n.noSharedYetBody)],
              )
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 32),
                itemCount: list.length + 1,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return ListTile(
                      title: Text(context.l10n.pullToFetch),
                      trailing: _syncing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : IconButton(icon: const Icon(Icons.sync), onPressed: _sync),
                    );
                  }
                  final s = list[i - 1];
                  final r = local[s.id];
                  final accepted = s.status == 'accepted';
                  Future<void> decide(bool accept) async {
                    try {
                      await ref.read(syncProvider)!.decide(s, accept: accept);
                      ref.invalidate(submissionsProvider);
                    } catch (e) {
                      if (context.mounted) showSnack(context, '$e');
                    }
                  }

                  return ListTile(
                    onTap: r != null
                        ? () => context.push('/receipt/${r.id}')
                        : () => _preview(context, ref, s),
                    title: Text(r?.merchant.isNotEmpty == true ? r!.merchant : s.uploaderEmail),
                    subtitle: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          DateFormat.MMMd().add_jm().format(s.createdAt.toLocal()),
                          style: Samipe.data(size: 11, color: Samipe.subtle),
                        ),
                        if (r != null) Text('· ${s.uploaderEmail}', style: const TextStyle(fontSize: 12)),
                        if (s.isPending)
                          StatusPill(context.l10n.needsApproval, tone: PillTone.awaiting)
                        else
                          StatusPill(
                            accepted ? context.l10n.accepted : context.l10n.rejected,
                            tone: accepted ? PillTone.approved : PillTone.conflict,
                          ),
                        if (accepted && r == null)
                          StatusPill(context.l10n.waitingToRead, tone: PillTone.clarification),
                        if (r?.duplicateOfId != null)
                          StatusPill(context.l10n.possibleDuplicate, tone: PillTone.awaiting),
                      ],
                    ),
                    trailing: s.isPending
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: context.l10n.reject,
                                icon: const Icon(Icons.close, color: Samipe.red),
                                onPressed: () => decide(false),
                              ),
                              IconButton(
                                tooltip: context.l10n.accept,
                                icon: const Icon(Icons.check, color: Samipe.green700),
                                onPressed: () => decide(true),
                              ),
                            ],
                          )
                        : TextButton(
                            onPressed: () => decide(!accepted),
                            child: Text(accepted ? context.l10n.reject : context.l10n.accept),
                          ),
                  );
                },
              ),
      ),
    );
  }
}

/// Shows a shared image before the owner decides on it.
Future<void> _preview(BuildContext context, WidgetRef ref, Submission s) async {
  final collab = ref.read(collabProvider);
  if (collab == null) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.uploaderEmail),
      content: SizedBox(
        width: 320,
        child: s.mimeType == 'application/pdf'
            ? Text(ctx.l10n.pdfPreviewNote)
            : FutureBuilder(
                future: collab.download(s.storagePath),
                builder: (_, snap) => snap.hasData
                    ? InteractiveViewer(child: Image.memory(snap.data!))
                    : snap.hasError
                    ? Text('${snap.error}')
                    : const Center(child: CircularProgressIndicator()),
              ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.done))],
    ),
  );
}

class _PeopleTab extends ConsumerWidget {
  const _PeopleTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(membersProvider);
    final collab = ref.read(collabProvider)!;
    // Secondary users (invited into someone else's account) can't invite.
    final invitedInto = ref.watch(sharedWithMeProvider).value ?? const [];
    if (invitedInto.isNotEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyState(
            title: context.l10n.inviteSomeone,
            body: context.l10n.secondaryNoInvite(invitedInto.map((l) => l.ownerEmail).join(', ')),
          ),
        ],
      );
    }

    Future<void> invite() async {
      final c = TextEditingController();
      final email = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.inviteSomeone),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.inviteBody),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: context.l10n.email),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: Text(context.l10n.sendInvite),
            ),
          ],
        ),
      );
      if (email == null || email.isEmpty) return;
      try {
        await collab.invite(email);
        ref.invalidate(membersProvider);
        if (context.mounted) showSnack(context, context.l10n.inviteSent(email));
      } catch (e) {
        if (context.mounted) showSnack(context, context.l10n.errInvite('$e'));
      }
    }

    return members.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(title: context.l10n.couldntLoad, body: '$e'),
      data: (list) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: invite,
            icon: const Icon(Icons.person_add_alt),
            label: Text(context.l10n.inviteSomeone),
          ),
          const SizedBox(height: 8),
          Text(context.l10n.peopleIntro, style: const TextStyle(color: Samipe.muted, fontSize: 13)),
          const SizedBox(height: 6),
          Text(context.l10n.peopleOwnAccount, style: const TextStyle(color: Samipe.muted, fontSize: 13)),
          if (list.isNotEmpty)
            Section(
              title: context.l10n.peopleCount(list.length),
              child: Card(
                child: Column(children: [for (final m in list) _MemberTile(m: m)]),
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
    return Column(
      children: [
        ListTile(
          title: Text(m.email),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                StatusPill(
                  m.status == 'active' ? context.l10n.joined : context.l10n.invited,
                  tone: m.status == 'active' ? PillTone.approved : PillTone.clarification,
                ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'revoke') {
                await collab.revoke(m.id);
                ref.invalidate(membersProvider);
              }
            },
            itemBuilder: (_) => [PopupMenuItem(value: 'revoke', child: Text(context.l10n.removeAccess))],
          ),
        ),
        SwitchListTile(
          dense: true,
          title: Text(context.l10n.autoAccept),
          subtitle: Text(autoAccept ? context.l10n.autoAcceptOn : context.l10n.autoAcceptOff),
          value: autoAccept,
          onChanged: (v) async {
            await collab.setDefaultAction(m.id, v ? 'accept' : 'reject');
            ref.invalidate(membersProvider);
          },
        ),
        const Divider(),
      ],
    );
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
                ? EmptyState(title: context.l10n.noInvites, body: context.l10n.noInvitesBody)
                : Section(
                    title: context.l10n.canAddFor,
                    child: Card(
                      child: Column(
                        children: [
                          for (final x in l)
                            ListTile(leading: const Icon(Icons.person_outline), title: Text(x.ownerEmail)),
                        ],
                      ),
                    ),
                  ),
            orElse: () => const LinearProgressIndicator(),
          ),
          mine.maybeWhen(
            data: (subs) => subs.isEmpty
                ? const SizedBox.shrink()
                : Section(
                    title: context.l10n.sentByYou,
                    child: Card(
                      child: Column(
                        children: [
                          for (final s in subs.take(30))
                            ListTile(
                              dense: true,
                              title: Text(DateFormat.yMMMd().add_jm().format(s.createdAt.toLocal())),
                              trailing: StatusPill(
                                s.isPending
                                    ? context.l10n.needsApproval
                                    : s.status == 'accepted'
                                    ? context.l10n.accepted
                                    : context.l10n.rejected,
                                tone: s.isPending
                                    ? PillTone.awaiting
                                    : s.status == 'accepted'
                                    ? PillTone.approved
                                    : PillTone.conflict,
                              ),
                            ),
                        ],
                      ),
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
