import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../data/db.dart';
import '../fx_service.dart';

/// Builds the .xlsx workbook: Receipts, Items, By month, By category.
Uint8List buildWorkbook({
  required List<Receipt> receipts,
  required List<ReceiptItem> items,
  required Map<String, String> categoryNames,
  required String baseCurrency,
  required Map<String, double> perUsd,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  excel.rename(defaultSheet, 'Receipts');

  CellValue t(String? s) => TextCellValue(s ?? '');
  CellValue n(double? v) => v == null ? TextCellValue('') : DoubleCellValue(v);
  CellValue d(DateTime v) => DateCellValue(year: v.year, month: v.month, day: v.day);
  String cat(String? id) => categoryNames[id] ?? 'Other';
  double? toBase(Receipt r) => receiptToBase(r, r.total, baseCurrency, perUsd);

  final rs = excel['Receipts'];
  rs.appendRow([
    t('Date'), t('Merchant'), t('Invoice no.'), t('Category'), t('Currency'), t('Subtotal'), t('Tax'),
    t('Tip'), t('Discount'), t('Total'), t('Total ($baseCurrency)'), t('Payment'),
    t('Added by'), t('Receipt ID'),
  ]);
  for (final r in receipts) {
    rs.appendRow([
      d(r.purchaseDate), t(r.merchant), t(r.invoiceNumber), t(cat(r.categoryId)), t(r.currency),
      n(r.subtotal), n(r.taxTotal), n(r.tip), n(r.discount), n(r.total), n(toBase(r)),
      t(r.paymentMethod), t(r.uploadedByEmail ?? 'Me'), t(r.id),
    ]);
  }

  final byId = {for (final r in receipts) r.id: r};
  final is_ = excel['Items'];
  is_.appendRow([
    t('Date'), t('Merchant'), t('Item'), t('Qty'), t('Unit price'), t('Amount'),
    t('Currency'), t('Category'), t('Receipt ID'),
  ]);
  for (final i in items) {
    final r = byId[i.receiptId];
    if (r == null) continue;
    is_.appendRow([
      d(r.purchaseDate), t(r.merchant), t(i.name), n(i.quantity), n(i.unitPrice),
      n(i.amount), t(r.currency), t(cat(i.categoryId ?? r.categoryId)), t(r.id),
    ]);
  }

  // By month: subtotal per currency, plus the base-currency total.
  final month = DateFormat('yyyy-MM');
  final monthCur = <String, Map<String, double>>{};
  final monthBase = <String, double>{};
  for (final r in receipts) {
    final m = month.format(r.purchaseDate);
    final perCur = monthCur.putIfAbsent(m, () => {});
    perCur[r.currency] = (perCur[r.currency] ?? 0) + r.total;
    final b = toBase(r);
    if (b != null) monthBase[m] = (monthBase[m] ?? 0) + b;
  }
  final ms = excel['By month'];
  ms.appendRow([t('Month'), t('Currency'), t('Total'), t('Month total ($baseCurrency)')]);
  for (final m in monthCur.keys.toList()..sort()) {
    var first = true;
    for (final e in monthCur[m]!.entries) {
      ms.appendRow([t(m), t(e.key), n(e.value), first ? n(monthBase[m]) : t('')]);
      first = false;
    }
  }

  final catBase = <String, double>{};
  for (final r in receipts) {
    final b = toBase(r);
    if (b == null) continue;
    final c = cat(r.categoryId);
    catBase[c] = (catBase[c] ?? 0) + b;
  }
  final cs = excel['By category'];
  cs.appendRow([t('Category'), t('Total ($baseCurrency)')]);
  final sorted = catBase.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  for (final e in sorted) {
    cs.appendRow([t(e.key), n(e.value)]);
  }

  excel.setDefaultSheet('Receipts');
  return Uint8List.fromList(excel.save()!);
}
