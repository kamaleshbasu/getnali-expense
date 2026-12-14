import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

/// Makes a backup file and opens the share sheet (Drive, Files, email…).
Future<void> runBackup(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  try {
    final svc = ref.read(backupProvider);
    final file = await svc.create();
    final res = await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'application/zip')], subject: l.backupSubject),
    );
    if (res.status != ShareResultStatus.dismissed) {
      await svc.markBackedUp();
      ref.invalidate(backupDueProvider);
      ref.invalidate(backupProvider);
      if (context.mounted) showSnack(context, l.backupSaved);
    }
  } catch (e) {
    if (context.mounted) showSnack(context, l.backupFailed('$e'));
  }
}

/// Back up and Restore rows for Settings → Data.
class BackupTiles extends ConsumerStatefulWidget {
  const BackupTiles({super.key});
  @override
  ConsumerState<BackupTiles> createState() => _BackupTilesState();
}

class _BackupTilesState extends ConsumerState<BackupTiles> {
  bool _busy = false;

  Future<void> _backup() async {
    setState(() => _busy = true);
    await runBackup(context, ref);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _restore() async {
    final l = context.l10n;
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await ref.read(backupProvider).restore(File(files.first.xFile.path));
      if (mounted) showSnack(context, l.restoreDone(r.added, r.skipped));
    } catch (e) {
      if (mounted) showSnack(context, l.restoreFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final last = ref.watch(backupProvider).lastBackupAt;
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.save_alt),
          title: Text(l.backUp),
          subtitle: Text(
            last == null ? l.backupNever : l.backupLast(DateFormat.yMMMd().format(last)),
            style: TextStyle(color: last == null ? Samipe.red : null),
          ),
          trailing: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
          onTap: _busy ? null : _backup,
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: Text(l.restore),
          subtitle: Text(l.restoreSub),
          onTap: _busy ? null : _restore,
        ),
      ],
    );
  }
}

/// Dashboard reminder when no backup was made in the last 30 days.
class BackupReminder extends ConsumerWidget {
  const BackupReminder({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(backupDueProvider).value != true) return const SizedBox.shrink();
    final l = context.l10n;
    return Card(
      color: Samipe.red50,
      child: ListTile(
        leading: const Icon(Icons.warning_amber_rounded, color: Samipe.red),
        title: Text(l.backupReminderTitle),
        subtitle: Text(l.backupReminderBody),
        trailing: TextButton(onPressed: () => runBackup(context, ref), child: Text(l.backUp)),
      ),
    );
  }
}
