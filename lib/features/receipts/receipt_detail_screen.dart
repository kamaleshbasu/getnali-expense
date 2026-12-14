import 'dart:io';

import 'package:expenses/l10n/l10n.dart';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../data/db.dart';
import '../../data/receipt_repository.dart';
import '../../providers.dart';
import '../../services/fx_service.dart';
import '../../widgets/common.dart';

final _detailProvider = StreamProvider.family<ReceiptWithDetails?, String>(
  (ref, id) => ref.watch(repoProvider).watchDetails(id),
);

class ReceiptDetailScreen extends ConsumerWidget {
  const ReceiptDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_detailProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.receipt),
        actions: [
          IconButton(
            tooltip: context.l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (d) => d == null
            ? EmptyState(title: context.l10n.receiptNotFound, body: context.l10n.maybeDeleted)
            : _Body(d: d),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.deleteReceiptTitle),
        content: Text(context.l10n.deleteReceiptBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.keep)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Samipe.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(archiveProvider)?.deleteFromArchive([id]);
    } catch (_) {}
    await ref.read(repoProvider).deleteReceipt(id);
    if (context.mounted) context.pop();
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.d});
  final ReceiptWithDetails d;

  ReceiptRepository _repo(WidgetRef ref) => ref.read(repoProvider);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = d.receipt;
    final cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final cat = cats.where((c) => c.id == r.categoryId).firstOrNull;
    final cur = r.currency;
    final base = ref.watch(settingsProvider).baseCurrency;
    final converted = receiptToBase(r, r.total, base, ref.watch(fxProvider).rates);

    Future<void> save(ReceiptsCompanion c) => _repo(ref).updateReceipt(r.id, c);
    final discountRow = _AmountRow(
      context.l10n.discount,
      r.discount,
      cur,
      (v) => save(ReceiptsCompanion(discount: Value(v))),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (r.duplicateOfId != null && r.status == 'accepted')
          _Banner(
            tone: PillTone.awaiting,
            title: context.l10n.possibleDuplicate,
            body: context.l10n.duplicateBody,
            actions: [
              TextButton(
                onPressed: () => context.push('/receipt/${r.duplicateOfId}'),
                child: Text(context.l10n.viewOther),
              ),
              TextButton(
                onPressed: () => save(const ReceiptsCompanion(duplicateOfId: Value(null))),
                child: Text(context.l10n.notDuplicate),
              ),
            ],
          ),
        if (r.needsReview && r.notes != null && r.status == 'accepted')
          _Banner(
            tone: PillTone.clarification,
            title: context.l10n.checkDetails,
            body: r.notes!,
            actions: [
              TextButton(
                onPressed: () => save(const ReceiptsCompanion(needsReview: Value(false))),
                child: Text(context.l10n.looksRight),
              ),
            ],
          ),
        if (r.uploadedByEmail != null) _InviteeStatus(receipt: r),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.merchant.isEmpty ? context.l10n.unknownMerchant : r.merchant,
                    style: Samipe.display(28),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat.yMMMEd().format(r.purchaseDate).toUpperCase(),
                    style: Samipe.data(color: Samipe.muted),
                  ),
                  const SizedBox(height: 14),
                  Text(formatMoney(r.total, cur), style: Samipe.display(36)),
                  if (cur != base && converted != null)
                    Text('≈ ${formatMoney(converted, base)}', style: Samipe.data(color: Samipe.muted)),
                ],
              ),
            ),
            if (r.imagePath != null)
              _Thumb(path: r.imagePath!, mime: r.mimeType)
            else if (r.archivedAt != null)
              _ArchivedThumb(receipt: r),
          ],
        ),
        Section(
          title: context.l10n.details,
          child: Card(
            child: Column(
              children: [
                _EditRow(
                  label: context.l10n.merchant,
                  value: r.merchant,
                  onTap: () async {
                    final v = await _text(context, context.l10n.merchant, r.merchant);
                    if (v != null) await save(ReceiptsCompanion(merchant: Value(v)));
                  },
                ),
                _EditRow(
                  label: context.l10n.date,
                  value: DateFormat.yMMMd().format(r.purchaseDate),
                  onTap: () async {
                    final v = await showDatePicker(
                      context: context,
                      initialDate: r.purchaseDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (v != null) await save(ReceiptsCompanion(purchaseDate: Value(v)));
                  },
                ),
                _EditRow(
                  label: context.l10n.category,
                  value: cat?.name ?? context.l10n.other,
                  onTap: () async {
                    final v = await showModalBottomSheet<String>(
                      context: context,
                      showDragHandle: true,
                      builder: (ctx) => ListView(
                        shrinkWrap: true,
                        children: [
                          for (final c in cats)
                            ListTile(
                              leading: Icon(iconFor(c.iconCodePoint)),
                              title: Text(c.name),
                              selected: c.id == r.categoryId,
                              onTap: () => Navigator.pop(ctx, c.id),
                            ),
                        ],
                      ),
                    );
                    if (v != null) await save(ReceiptsCompanion(categoryId: Value(v)));
                  },
                ),
                _EditRow(
                  label: context.l10n.currency,
                  value: cur,
                  onTap: () async {
                    final v = await _text(context, context.l10n.currencyPrompt, cur);
                    if (v != null && v.trim().length == 3) {
                      await save(ReceiptsCompanion(currency: Value(v.trim().toUpperCase())));
                      await _repo(ref).freezeRates(base, ref.read(fxProvider).convert);
                    }
                  },
                ),
                _EditRow(
                  label: context.l10n.payment,
                  value: r.paymentMethod ?? '—',
                  onTap: () async {
                    final v = await _text(context, context.l10n.paymentMethod, r.paymentMethod ?? '');
                    if (v != null) await save(ReceiptsCompanion(paymentMethod: Value(v)));
                  },
                ),
                _EditRow(
                  label: context.l10n.invoiceNumber,
                  value: r.invoiceNumber ?? '—',
                  onTap: () async {
                    final v = await _text(context, context.l10n.invoiceNumber, r.invoiceNumber ?? '');
                    if (v != null) {
                      await save(ReceiptsCompanion(invoiceNumber: Value(v.trim().isEmpty ? null : v.trim())));
                    }
                  },
                ),
                if (r.uploadedByEmail != null)
                  _EditRow(label: context.l10n.addedBy, value: r.uploadedByEmail!),
              ],
            ),
          ),
        ),
        Section(
          title: context.l10n.itemsCount(d.items.length),
          trailing: TextButton.icon(
            onPressed: () async {
              final v = await _itemDialog(context, null, cur);
              if (v != null) await _repo(ref).addItem(r.id, v.$1, v.$3);
            },
            icon: const Icon(Icons.add, size: 18),
            label: Text(context.l10n.add),
          ),
          child: Card(
            child: Column(
              children: [
                if (d.items.isEmpty)
                  ListTile(
                    title: Text(context.l10n.noItems, style: TextStyle(color: Samipe.muted)),
                  ),
                for (final i in d.items)
                  Dismissible(
                    key: ValueKey(i.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Samipe.red50,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      child: const Icon(Icons.delete_outline, color: Samipe.red),
                    ),
                    onDismissed: (_) => _repo(ref).deleteItem(i.id),
                    child: ListTile(
                      dense: true,
                      title: Text(i.name),
                      subtitle: i.quantity != 1 || i.unitPrice != null
                          ? Text(
                              '${_qty(i.quantity)} × ${i.unitPrice == null ? '' : formatMoney(i.unitPrice!, cur)}',
                              style: Samipe.data(size: 11, color: Samipe.muted),
                            )
                          : null,
                      trailing: Text(formatMoney(i.amount, cur), style: Samipe.data()),
                      onTap: () async {
                        final v = await _itemDialog(context, i, cur);
                        if (v != null) {
                          await _repo(ref).updateItem(
                            i.id,
                            ReceiptItemsCompanion(
                              name: Value(v.$1),
                              quantity: Value(v.$2),
                              amount: Value(v.$3),
                            ),
                          );
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        Section(
          title: context.l10n.totals,
          child: Card(
            child: Column(
              children: [
                // A discount taken before tax sits above the subtotal, so the
                // rows read top to bottom the way the receipt worked it out.
                if (r.discount != 0 && r.discountBeforeTax) discountRow,
                _AmountRow(
                  context.l10n.subtotal,
                  r.subtotal,
                  cur,
                  (v) => save(ReceiptsCompanion(subtotal: Value(v))),
                ),
                for (final t in d.taxes)
                  _EditRow(
                    label: t.ratePercent == null
                        ? t.label
                        : '${t.label} (${t.ratePercent!.toStringAsFixed(t.ratePercent! % 1 == 0 ? 0 : 2)}%)',
                    value: formatMoney(t.amount, cur),
                    mono: true,
                  ),
                _AmountRow(
                  context.l10n.taxTotal,
                  r.taxTotal,
                  cur,
                  (v) => save(ReceiptsCompanion(taxTotal: Value(v))),
                ),
                if (r.tip != 0)
                  _AmountRow(context.l10n.tip, r.tip, cur, (v) => save(ReceiptsCompanion(tip: Value(v)))),
                if (r.discount != 0 && !r.discountBeforeTax) discountRow,
                _AmountRow(
                  context.l10n.total,
                  r.total,
                  cur,
                  (v) => save(ReceiptsCompanion(total: Value(v))),
                  strong: true,
                ),
                if (r.discount != 0)
                  SwitchListTile(
                    dense: true,
                    title: Text(context.l10n.discountBeforeTax),
                    subtitle: Text(context.l10n.discountBeforeTaxHint),
                    value: r.discountBeforeTax,
                    onChanged: (v) => save(ReceiptsCompanion(discountBeforeTax: Value(v))),
                  ),
              ],
            ),
          ),
        ),
        Section(title: context.l10n.history, child: Card(child: _History(receipt: r))),
        if (r.llmModel != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              context.l10n.readBy(r.llmModel ?? ''),
              style: Samipe.data(size: 11, color: Samipe.subtle),
            ),
          ),
      ],
    );
  }

  static String _qty(double q) => q % 1 == 0 ? q.toInt().toString() : q.toString();

  Future<String?> _text(BuildContext context, String label, String initial) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(context.l10n.save)),
        ],
      ),
    );
  }

  Future<(String, double, double)?> _itemDialog(BuildContext context, ReceiptItem? i, String cur) {
    final name = TextEditingController(text: i?.name ?? '');
    final qty = TextEditingController(text: i == null ? '1' : _qty(i.quantity));
    final amount = TextEditingController(text: i?.amount.toStringAsFixed(minorUnits(cur)) ?? '');
    return showDialog<(String, double, double)>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(i == null ? context.l10n.addItem : context.l10n.editItem),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: context.l10n.item),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: context.l10n.qty),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: context.l10n.amountIn(cur)),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
          FilledButton(
            onPressed: () {
              final a = double.tryParse(amount.text.replaceAll(',', ''));
              if (name.text.trim().isEmpty || a == null) return;
              Navigator.pop(ctx, (name.text.trim(), double.tryParse(qty.text) ?? 1, a));
            },
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
  }
}

/// Audit trail: who entered the receipt and when, and who approved it.
class _History extends StatelessWidget {
  const _History({required this.receipt});
  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final r = receipt;
    String when(DateTime d) => DateFormat.yMMMd().add_jm().format(d.toLocal());
    final shared = r.uploadedByEmail != null;
    final rows = <(String, String)>[
      (context.l10n.historyEntered, '${when(r.createdAt)} · ${r.uploadedByEmail ?? context.l10n.historyYou}'),
      if (shared && r.decidedAt != null)
        (
          r.status == 'accepted' ? context.l10n.historyApproved : context.l10n.historyRejected,
          '${when(r.decidedAt!)} · ${context.l10n.historyYou}',
        )
      else if (shared && r.status == 'accepted')
        (context.l10n.historyApproved, context.l10n.historyAuto),
      if (r.updatedAt.difference(r.createdAt).inSeconds > 5 &&
          (r.decidedAt == null || r.updatedAt.difference(r.decidedAt!).inSeconds.abs() > 5))
        (context.l10n.historyEdited, '${when(r.updatedAt)} · ${context.l10n.historyYou}'),
    ];
    return Column(
      children: [
        for (final (label, value) in rows)
          ListTile(
            dense: true,
            title: Text(label, style: const TextStyle(color: Samipe.muted)),
            trailing: Text(value, style: Samipe.data(size: 12)),
          ),
      ],
    );
  }
}

class _InviteeStatus extends ConsumerWidget {
  const _InviteeStatus({required this.receipt});
  final Receipt receipt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accepted = receipt.status == 'accepted';
    Future<void> set(String status) async {
      await ref.read(repoProvider).setStatus(receipt.id, status);
      final sid = receipt.submissionId;
      if (sid != null) {
        try {
          await ref.read(collabProvider)?.setSubmissionStatus(sid, status);
        } catch (_) {}
        ref.invalidate(submissionsProvider);
      }
    }

    return _Banner(
      tone: accepted ? PillTone.approved : PillTone.conflict,
      title: accepted ? context.l10n.accepted : context.l10n.rejected,
      body: accepted
          ? context.l10n.addedByBodyAccepted(receipt.uploadedByEmail ?? '')
          : context.l10n.addedByBodyRejected(receipt.uploadedByEmail ?? ''),
      actions: [
        TextButton(
          onPressed: () => set(accepted ? 'rejected' : 'accepted'),
          child: Text(accepted ? context.l10n.reject : context.l10n.accept),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.tone, required this.title, required this.body, this.actions = const []});
  final PillTone tone;
  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final bg = switch (tone) {
      PillTone.approved => Samipe.mint50,
      PillTone.awaiting => Samipe.coral50,
      PillTone.clarification => Samipe.yellow50,
      PillTone.conflict => Samipe.red50,
      PillTone.neutral => Samipe.panel,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Samipe.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill(title, tone: tone),
          const SizedBox(height: 6),
          Text(body),
          if (actions.isNotEmpty) Wrap(children: actions),
        ],
      ),
    );
  }
}

class _EditRow extends StatelessWidget {
  const _EditRow({required this.label, required this.value, this.onTap, this.mono = false});
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool mono;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    onTap: onTap,
    title: Text(label, style: const TextStyle(color: Samipe.muted)),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: Text(
            value.isEmpty ? '—' : value,
            overflow: TextOverflow.ellipsis,
            style: mono ? Samipe.data() : const TextStyle(fontSize: 15),
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 4),
          const Icon(Icons.edit_outlined, size: 16, color: Samipe.subtle),
        ],
      ],
    ),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.value, this.currency, this.onSave, {this.strong = false});
  final String label;
  final double value;
  final String currency;
  final Future<void> Function(double) onSave;
  final bool strong;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    title: Text(
      label,
      style: TextStyle(
        color: strong ? Samipe.ink : Samipe.muted,
        fontWeight: strong ? FontWeight.w600 : null,
      ),
    ),
    trailing: Text(
      formatMoney(value, currency),
      style: Samipe.data(size: strong ? 16 : 13, weight: strong ? FontWeight.w600 : null),
    ),
    onTap: () async {
      final c = TextEditingController(text: value.toStringAsFixed(minorUnits(currency)));
      final v = await showDialog<double>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$label ($currency)'),
          content: TextField(
            controller: c,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.l10n.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, double.tryParse(c.text.replaceAll(',', ''))),
              child: Text(context.l10n.save),
            ),
          ],
        ),
      );
      if (v != null) await onSave(roundMoney(v, currency));
    },
  );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.path, this.mime});
  final String path;
  final String? mime;

  @override
  Widget build(BuildContext context) {
    final isPdf = mime == 'application/pdf';
    final file = File(path);
    return GestureDetector(
      onTap: isPdf
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(),
                  body: InteractiveViewer(maxScale: 5, child: Center(child: Image.file(file))),
                ),
              ),
            ),
      child: Container(
        width: 84,
        height: 112,
        decoration: BoxDecoration(
          border: Border.all(color: Samipe.line),
          borderRadius: BorderRadius.circular(Samipe.radiusMd),
          color: Samipe.surface,
        ),
        clipBehavior: Clip.antiAlias,
        child: isPdf || !file.existsSync()
            ? const Icon(Icons.picture_as_pdf_outlined, color: Samipe.green700)
            : Image.file(file, fit: BoxFit.cover, cacheWidth: 200),
      ),
    );
  }
}

class _ArchivedThumb extends ConsumerStatefulWidget {
  const _ArchivedThumb({required this.receipt});
  final Receipt receipt;
  @override
  ConsumerState<_ArchivedThumb> createState() => _ArchivedThumbState();
}

class _ArchivedThumbState extends ConsumerState<_ArchivedThumb> {
  bool _busy = false;

  Future<void> _restore() async {
    final svc = ref.read(archiveProvider);
    if (svc == null) {
      showSnack(context, context.l10n.signInToRestore);
      return;
    }
    setState(() => _busy = true);
    try {
      final n = await svc.restore([widget.receipt]);
      if (mounted && n == 0) showSnack(context, context.l10n.errRestoreImage);
    } catch (e) {
      if (mounted) showSnack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: _busy ? null : _restore,
    child: Container(
      width: 84,
      height: 112,
      decoration: BoxDecoration(
        border: Border.all(color: Samipe.line),
        borderRadius: BorderRadius.circular(Samipe.radiusMd),
        color: Samipe.surface,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.cloud_download_outlined, color: Samipe.green700),
          const SizedBox(height: 6),
          Text(context.l10n.archivedLabel, style: Samipe.label().copyWith(fontSize: 9)),
          Text(context.l10n.tapToRestore, style: Samipe.data(size: 9, color: Samipe.muted)),
        ],
      ),
    ),
  );
}
