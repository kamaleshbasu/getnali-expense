import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

enum _Range { thisMonth, lastMonth, thisYear, lastYear, custom }

class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});
  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  _Range _range = _Range.thisMonth;
  DateTimeRange? _custom;
  bool _busy = false;

  /// [from, to) as local dates.
  (DateTime, DateTime) get _dates {
    final now = DateTime.now();
    return switch (_range) {
      _Range.thisMonth => (DateTime(now.year, now.month), DateTime(now.year, now.month + 1)),
      _Range.lastMonth => (DateTime(now.year, now.month - 1), DateTime(now.year, now.month)),
      _Range.thisYear => (DateTime(now.year), DateTime(now.year + 1)),
      _Range.lastYear => (DateTime(now.year - 1), DateTime(now.year)),
      _Range.custom =>
        _custom == null
            ? (DateTime(now.year, now.month), DateTime(now.year, now.month + 1))
            : (_custom!.start, _custom!.end.add(const Duration(days: 1))),
    };
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) showSnack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() => _run(() async {
    final (from, to) = _dates;
    final svc = ref.read(exportProvider);
    final file = await svc.build(from, to, ref.read(settingsProvider).baseCurrency);
    await svc.share(file);
  });

  @override
  Widget build(BuildContext context) {
    final (from, to) = _dates;
    final f = DateFormat.yMMMd();
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.export)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Eyebrow(context.l10n.period),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (r, label) in [
                (_Range.thisMonth, context.l10n.thisMonth),
                (_Range.lastMonth, context.l10n.lastMonth),
                (_Range.thisYear, context.l10n.thisYear),
                (_Range.lastYear, context.l10n.lastYear),
                (_Range.custom, context.l10n.custom),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _range == r,
                  onSelected: (_) async {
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
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.dateRange(f.format(from), f.format(to.subtract(const Duration(days: 1)))),
            style: Samipe.data(color: Samipe.muted),
          ),
          const SizedBox(height: 8),
          const Text(
            'An Excel file with sheets for receipts, items, monthly totals per currency, '
            'and categories.',
            style: TextStyle(color: Samipe.muted, fontSize: 13),
          ),
          Section(
            title: context.l10n.send,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _share,
                  icon: const Icon(Icons.ios_share),
                  label: Text(context.l10n.exportAndShare),
                ),
                const SizedBox(height: 6),
                Text(context.l10n.exportShareNote, style: const TextStyle(color: Samipe.muted, fontSize: 13)),
              ],
            ),
          ),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
        ],
      ),
    );
  }
}
