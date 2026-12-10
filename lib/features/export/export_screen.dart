import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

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
  late final TextEditingController _email;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(
      text: ref.read(settingsProvider).exportEmail ?? ref.read(currentUserProvider)?.email ?? '',
    );
  }

  /// [from, to) as local dates.
  (DateTime, DateTime) get _dates {
    final now = DateTime.now();
    return switch (_range) {
      _Range.thisMonth => (DateTime(now.year, now.month), DateTime(now.year, now.month + 1)),
      _Range.lastMonth => (DateTime(now.year, now.month - 1), DateTime(now.year, now.month)),
      _Range.thisYear => (DateTime(now.year), DateTime(now.year + 1)),
      _Range.lastYear => (DateTime(now.year - 1), DateTime(now.year)),
      _Range.custom => _custom == null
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

  Future<void> _sendEmail() => _run(() async {
        final to = _email.text.trim();
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(to)) {
          throw Exception('Enter a valid email address.');
        }
        await ref.read(settingsProvider.notifier).setExportEmail(to);
        final (from, to2) = _dates;
        final svc = ref.read(exportProvider);
        final file = await svc.build(from, to2, ref.read(settingsProvider).baseCurrency);
        await svc.email(file, to);
        if (mounted) showSnack(context, 'Sent ${file.filename} to $to.');
      });

  @override
  Widget build(BuildContext context) {
    final (from, to) = _dates;
    final f = DateFormat.yMMMd();
    final signedIn = ref.watch(collabProvider) != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Export')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Eyebrow('Period'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (r, label) in const [
              (_Range.thisMonth, 'This month'),
              (_Range.lastMonth, 'Last month'),
              (_Range.thisYear, 'This year'),
              (_Range.lastYear, 'Last year'),
              (_Range.custom, 'Custom'),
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
          ]),
          const SizedBox(height: 8),
          Text('${f.format(from)} – ${f.format(to.subtract(const Duration(days: 1)))}',
              style: Samipe.data(color: Samipe.muted)),
          const SizedBox(height: 8),
          const Text(
            'An Excel file with sheets for receipts, items, monthly totals per currency, '
            'and categories.',
            style: TextStyle(color: Samipe.muted, fontSize: 13),
          ),
          Section(
            title: 'Share',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: const Icon(Icons.ios_share),
                label: const Text('Share or save to Drive'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Opens the share sheet: Google Drive, Files, Mail, WhatsApp and more.',
                style: TextStyle(color: Samipe.muted, fontSize: 13),
              ),
            ]),
          ),
          Section(
            title: 'Email',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(
                controller: _email,
                enabled: signedIn,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Send to'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy || !signedIn ? null : _sendEmail,
                icon: const Icon(Icons.mail_outline),
                label: const Text('Email the spreadsheet'),
              ),
            ]),
          ),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
        ],
      ),
    );
  }
}
