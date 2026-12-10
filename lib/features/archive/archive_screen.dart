import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/env.dart';
import '../../core/theme.dart';
import '../../data/db.dart';
import '../../providers.dart';
import '../../services/archive_service.dart';
import '../../widgets/common.dart';

enum _Range { lastMonth, last3, thisYear, lastYear, olderThanYear, custom }

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});
  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  _Range _range = _Range.lastYear;
  DateTimeRange? _custom;
  List<Receipt> _onPhone = const [];
  List<Receipt> _inCloud = const [];
  int _bytes = 0;
  ArchiveProgress? _progress;
  String? _action;

  @override
  void initState() {
    super.initState();
    _load();
  }

  (DateTime, DateTime) get _dates {
    final now = DateTime.now();
    final m = DateTime(now.year, now.month);
    return switch (_range) {
      _Range.lastMonth => (DateTime(now.year, now.month - 1), m),
      _Range.last3 => (DateTime(now.year, now.month - 3), m),
      _Range.thisYear => (DateTime(now.year), DateTime(now.year, now.month, now.day + 1)),
      _Range.lastYear => (DateTime(now.year - 1), DateTime(now.year)),
      _Range.olderThanYear => (DateTime(2000), DateTime(now.year - 1, now.month, now.day)),
      _Range.custom => _custom == null
          ? (DateTime(now.year - 1), DateTime(now.year))
          : (_custom!.start, _custom!.end.add(const Duration(days: 1))),
    };
  }

  Future<void> _load() async {
    final repo = ref.read(repoProvider);
    final (from, to) = _dates;
    final onPhone = (await repo.withImagesBetween(from, to))
        .where((r) => File(r.imagePath!).existsSync())
        .toList();
    final inCloud = await repo.archivedOffPhoneBetween(from, to);
    var bytes = 0;
    for (final r in onPhone) {
      bytes += File(r.imagePath!).lengthSync();
    }
    if (!mounted) return;
    setState(() {
      _onPhone = onPhone;
      _inCloud = inCloud;
      _bytes = bytes;
    });
  }

  Future<void> _archive() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Archive ${_onPhone.length} images?'),
        content: const Text(
          'Each image is uploaded to your private cloud archive, then removed from this '
          'phone once it is safely stored. Receipt details and totals stay on the phone. '
          'You can restore images any time.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Archive')),
        ],
      ),
    );
    if (ok != true) return;
    await _run('archive', (svc) async {
      final n = await svc.archive(_onPhone, onProgress: (p) => setState(() => _progress = p));
      return 'Archived $n of ${_onPhone.length} images.';
    });
  }

  Future<void> _restore() => _run('restore', (svc) async {
        final n = await svc.restore(_inCloud, onProgress: (p) => setState(() => _progress = p));
        return 'Restored $n images to this phone.';
      });

  Future<void> _run(String action, Future<String> Function(ArchiveService) job) async {
    final svc = ref.read(archiveProvider);
    if (svc == null) return;
    setState(() {
      _action = action;
      _progress = null;
    });
    try {
      final msg = await job(svc);
      if (mounted) showSnack(context, msg);
    } catch (e) {
      if (mounted) showSnack(context, '$e');
    } finally {
      if (mounted) setState(() => _action = null);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(currentUserProvider) != null;
    final entitled = ref.watch(archiveEntitledProvider);
    final (from, to) = _dates;
    final f = DateFormat.yMMMd();
    final busy = _action != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud archive')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Free up space on your phone', style: Samipe.display(26)),
          const SizedBox(height: 8),
          const Text(
            'Move receipt images for a period to private cloud storage. '
            'Totals and items stay on the phone; images come back when you need them.',
            style: TextStyle(color: Samipe.muted),
          ),
          if (!Env.hasSupabase || !signedIn)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: StatusPill('Sign in to use the archive', tone: PillTone.clarification),
            )
          else
            entitled.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 24),
                child: LinearProgressIndicator(),
              ),
              error: (e, _) => Text('$e'),
              data: (ok) => Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(children: [
                  StatusPill(ok ? 'Active' : 'Paid feature',
                      tone: ok ? PillTone.approved : PillTone.awaiting),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ok
                          ? 'Your archive is active.'
                          : "Archiving isn't active on this account yet. You can still restore "
                              'anything you archived before.',
                      style: const TextStyle(color: Samipe.muted, fontSize: 13),
                    ),
                  ),
                ]),
              ),
            ),
          Section(
            title: 'Period',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (r, label) in const [
                  (_Range.lastMonth, 'Last month'),
                  (_Range.last3, 'Last 3 months'),
                  (_Range.thisYear, 'This year'),
                  (_Range.lastYear, 'Last year'),
                  (_Range.olderThanYear, 'Older than a year'),
                  (_Range.custom, 'Custom'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _range == r,
                    onSelected: busy
                        ? null
                        : (_) async {
                            if (r == _Range.custom) {
                              final picked = await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2000),
                                lastDate: DateTime.now(),
                              );
                              if (picked == null) return;
                              _custom = picked;
                            }
                            setState(() => _range = r);
                            await _load();
                          },
                  ),
              ]),
              const SizedBox(height: 8),
              Text('${f.format(from)} – ${f.format(to.subtract(const Duration(days: 1)))}',
                  style: Samipe.data(color: Samipe.muted)),
            ]),
          ),
          Section(
            title: 'On this phone',
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${_onPhone.length} images · ${_mb(_bytes)}', style: Samipe.display(22)),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: busy || _onPhone.isEmpty || entitled.value != true ? null : _archive,
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: const Text('Archive and remove from phone'),
                  ),
                ]),
              ),
            ),
          ),
          Section(
            title: 'In the archive',
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${_inCloud.length} images not on this phone', style: Samipe.display(22)),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: busy || _inCloud.isEmpty || !signedIn ? null : _restore,
                    icon: const Icon(Icons.cloud_download_outlined),
                    label: const Text('Restore to phone'),
                  ),
                ]),
              ),
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 20),
            LinearProgressIndicator(
              value: _progress == null || _progress!.total == 0
                  ? null
                  : _progress!.done / _progress!.total,
            ),
            const SizedBox(height: 6),
            Text(
              _progress == null
                  ? 'Starting…'
                  : '${_progress!.done} of ${_progress!.total}',
              style: Samipe.data(color: Samipe.muted),
            ),
          ],
        ],
      ),
    );
  }

  static String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
