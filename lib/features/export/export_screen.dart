import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../services/export/accounting_export.dart';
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
  ExportFormat _format = ExportFormat.excel;
  bool _images = false;

  AccountMapping get _mapping =>
      AccountMapping.fromJson(_format, ref.read(sharedPrefsProvider).getString('acctmap.${_format.name}'));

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
    final l10n = context.l10n;
    final bundle = await svc.build(
      from: from,
      to: to,
      baseCurrency: ref.read(settingsProvider).baseCurrency,
      format: _format,
      mapping: _format.isAccounting ? _mapping : null,
      includeImages: _images,
    );
    await svc.share(bundle);
    final notes = [
      if (bundle.skipped > 0) l10n.skippedNoRate(bundle.skipped),
      if (bundle.missingImages > 0) l10n.missingImages(bundle.missingImages),
    ];
    if (notes.isNotEmpty && mounted) showSnack(context, notes.join(' '));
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
          Section(
            title: context.l10n.formatLabel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<ExportFormat>(
                  initialValue: _format,
                  decoration: InputDecoration(labelText: context.l10n.formatLabel),
                  items: [
                    for (final f in ExportFormat.values) DropdownMenuItem(value: f, child: Text(f.label)),
                  ],
                  onChanged: (f) => setState(() => _format = f ?? _format),
                ),
                const SizedBox(height: 8),
                Text(_formatNote(context), style: const TextStyle(color: Samipe.muted, fontSize: 13)),
                if (_format.isAccounting)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.account_tree_outlined),
                    title: Text(context.l10n.accountMapping),
                    subtitle: Text(context.l10n.accountMappingSub(_format.label)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/export/mapping/${_format.name}'),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _images,
                  onChanged: (v) => setState(() => _images = v),
                  title: Text(context.l10n.includeImages),
                  subtitle: Text(context.l10n.includeImagesSub),
                ),
              ],
            ),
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

  String _formatNote(BuildContext context) {
    final l = context.l10n;
    final base = ref.read(settingsProvider).baseCurrency;
    return switch (_format) {
      ExportFormat.excel => l.exportIntro,
      ExportFormat.xero => l.formatNoteXero,
      ExportFormat.quickbooks || ExportFormat.sage => l.formatNoteBank(base, _format.label),
      ExportFormat.zoho => l.formatNoteZoho,
      ExportFormat.holded => l.formatNoteHolded(base),
      ExportFormat.alegra => l.formatNoteAlegra,
    };
  }
}
