import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../data/db.dart';
import '../fx_service.dart';

/// Export targets. [excel] is the full workbook; the rest match the import
/// formats of each accounting tool.
enum ExportFormat {
  excel('Excel', 'xlsx'),
  xero('Xero', 'csv'),
  quickbooks('QuickBooks Online', 'csv'),
  zoho('Zoho Books', 'csv'),
  sage('Sage Accounting', 'csv'),
  holded('Holded', 'xlsx'),
  alegra('Alegra', 'csv');

  const ExportFormat(this.label, this.extension);
  final String label;
  final String extension;

  bool get isAccounting => this != excel;

  /// Bank-statement style formats carry no account codes; the tool asks you to
  /// categorise each line after import.
  bool get usesAccounts => this == xero || this == zoho || this == holded || this == alegra;

  /// Formats with a single amount column in the base currency.
  bool get convertsToBase => this == quickbooks || this == sage || this == holded;

  bool get hasPaymentAccount => this == zoho || this == holded || this == alegra;

  String get defaultDateFormat => switch (this) {
    quickbooks => 'MM/dd/yyyy',
    excel || xero || zoho || sage || holded || alegra => 'dd/MM/yyyy',
  };

  String get defaultPaymentAccount => switch (this) {
    holded => '57000000 Caja, euros',
    alegra => 'Caja general',
    zoho => 'Petty Cash',
    _ => '',
  };

  String get defaultExpenseAccount => switch (this) {
    holded => '62900000 Otros servicios',
    _ => '',
  };

  String get mimeType =>
      extension == 'csv' ? 'text/csv' : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
}

const dateFormats = ['dd/MM/yyyy', 'MM/dd/yyyy', 'yyyy-MM-dd'];

/// Per-format account mapping, kept in shared preferences as JSON.
class AccountMapping {
  AccountMapping({
    Map<String, String>? categoryAccounts,
    this.paymentAccount = '',
    this.taxType = '',
    this.dateFormat = 'dd/MM/yyyy',
  }) : categoryAccounts = categoryAccounts ?? {};

  /// Category id → account code or name in the accounting tool.
  final Map<String, String> categoryAccounts;
  final String paymentAccount;
  final String taxType;
  final String dateFormat;

  factory AccountMapping.defaults(ExportFormat f) => AccountMapping(
    paymentAccount: f.defaultPaymentAccount,
    taxType: f == ExportFormat.xero ? 'Tax on Purchases' : '',
    dateFormat: f.defaultDateFormat,
  );

  factory AccountMapping.fromJson(ExportFormat f, String? s) {
    if (s == null) return AccountMapping.defaults(f);
    final j = jsonDecode(s) as Map<String, dynamic>;
    return AccountMapping(
      categoryAccounts: (j['categories'] as Map<String, dynamic>? ?? {}).cast<String, String>(),
      paymentAccount: j['payment'] as String? ?? f.defaultPaymentAccount,
      taxType: j['taxType'] as String? ?? '',
      dateFormat: j['dateFormat'] as String? ?? f.defaultDateFormat,
    );
  }

  String toJson() => jsonEncode({
    'categories': categoryAccounts,
    'payment': paymentAccount,
    'taxType': taxType,
    'dateFormat': dateFormat,
  });

  AccountMapping copyWith({
    Map<String, String>? categoryAccounts,
    String? paymentAccount,
    String? taxType,
    String? dateFormat,
  }) => AccountMapping(
    categoryAccounts: categoryAccounts ?? this.categoryAccounts,
    paymentAccount: paymentAccount ?? this.paymentAccount,
    taxType: taxType ?? this.taxType,
    dateFormat: dateFormat ?? this.dateFormat,
  );
}

/// The printed invoice number, so the books can be matched to the paper.
String inv(Receipt r) => (r.invoiceNumber ?? '').isEmpty ? '' : ' · #${r.invoiceNumber}';

/// Short, stable reference that links a CSV row to its image in the ZIP.
String receiptRef(Receipt r) => 'R-${r.id.replaceAll('-', '').substring(0, 8).toUpperCase()}';

class AccountingFile {
  AccountingFile(this.bytes, this.skipped);
  final Uint8List bytes;

  /// Receipts left out because no exchange rate was available.
  final int skipped;
}

AccountingFile buildAccountingFile({
  required ExportFormat format,
  required List<Receipt> receipts,
  required Map<String, String> categoryNames,
  required AccountMapping mapping,
  required String baseCurrency,
  required Map<String, double> perUsd,
}) {
  final df = DateFormat(mapping.dateFormat);
  String cat(Receipt r) => categoryNames[r.categoryId] ?? 'Other';
  String account(Receipt r) {
    final m = mapping.categoryAccounts[r.categoryId]?.trim() ?? '';
    if (m.isNotEmpty) return m;
    return format.defaultExpenseAccount.isNotEmpty ? format.defaultExpenseAccount : cat(r);
  }

  String merchant(Receipt r) => r.merchant.trim().isEmpty ? 'Unknown' : r.merchant.trim();
  String money(double v) => v.toStringAsFixed(2);

  var skipped = 0;
  final rows = <List<String>>[];

  double? base(Receipt r) {
    final v = receiptToBase(r, r.total, baseCurrency, perUsd);
    if (v == null) skipped++;
    return v == null ? null : (v * 100).roundToDouble() / 100;
  }

  switch (format) {
    case ExportFormat.excel:
      throw ArgumentError('Use buildWorkbook for the Excel export');

    case ExportFormat.xero:
      // Xero "Import bills" template. One line per receipt.
      rows.add([
        '*ContactName',
        'EmailAddress',
        'POAddressLine1',
        'POAddressLine2',
        'POAddressLine3',
        'POAddressLine4',
        'POCity',
        'PORegion',
        'POPostalCode',
        'POCountry',
        '*InvoiceNumber',
        '*InvoiceDate',
        '*DueDate',
        'Total',
        'InventoryItemCode',
        'Description',
        '*Quantity',
        '*UnitAmount',
        '*AccountCode',
        '*TaxType',
        'TaxAmount',
        'TrackingName1',
        'TrackingOption1',
        'TrackingName2',
        'TrackingOption2',
        'Currency',
      ]);
      for (final r in receipts) {
        final tax = r.taxTotal;
        final d = df.format(r.purchaseDate);
        rows.add([
          merchant(r),
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          receiptRef(r),
          d,
          d,
          money(r.total),
          '',
          '${cat(r)} · ${merchant(r)}${inv(r)}',
          '1',
          money(r.total - tax),
          account(r),
          mapping.taxType,
          money(tax),
          '',
          '',
          '',
          '',
          r.currency,
        ]);
      }

    case ExportFormat.quickbooks:
      // QuickBooks Online bank upload, 3-column layout. Money out is negative.
      rows.add(['Date', 'Description', 'Amount']);
      for (final r in receipts) {
        final v = base(r);
        if (v == null) continue;
        rows.add([df.format(r.purchaseDate), '${merchant(r)} · ${cat(r)}${inv(r)} · ${receiptRef(r)}', money(-v)]);
      }

    case ExportFormat.sage:
      // Sage Accounting bank statement import. Money out is negative.
      rows.add(['Date', 'Reference', 'Description', 'Amount']);
      for (final r in receipts) {
        final v = base(r);
        if (v == null) continue;
        rows.add([df.format(r.purchaseDate), receiptRef(r), '${merchant(r)} · ${cat(r)}${inv(r)}', money(-v)]);
      }

    case ExportFormat.zoho:
      // Zoho Books "Import Expenses"; columns are matched on the Map Fields page.
      rows.add([
        'Expense Date',
        'Expense Account',
        'Paid Through',
        'Vendor',
        'Reference#',
        'Description',
        'Amount',
        'Currency Code',
        'Tax Amount',
      ]);
      for (final r in receipts) {
        rows.add([
          df.format(r.purchaseDate),
          account(r),
          mapping.paymentAccount,
          merchant(r),
          receiptRef(r),
          cat(r),
          money(r.total),
          r.currency,
          money(r.taxTotal),
        ]);
      }

    case ExportFormat.alegra:
      rows.add([
        'Fecha',
        'Proveedor',
        'Número',
        'Cuenta contable',
        'Forma de pago',
        'Descripción',
        'Subtotal',
        'Impuesto',
        'Total',
        'Moneda',
      ]);
      for (final r in receipts) {
        final tax = r.taxTotal;
        rows.add([
          df.format(r.purchaseDate),
          merchant(r),
          receiptRef(r),
          account(r),
          mapping.paymentAccount,
          cat(r),
          money(r.total - tax),
          money(tax),
          money(r.total),
          r.currency,
        ]);
      }

    case ExportFormat.holded:
      return AccountingFile(_holdedJournal(receipts, df, account, merchant, cat, mapping, base), skipped);
  }
  return AccountingFile(Uint8List.fromList(utf8.encode(toCsv(rows))), skipped);
}

/// Holded "Libro diario" import (Excel). Two lines per receipt: the expense
/// account in Debe, the payment account in Haber. Accounts are written as
/// "number name"; the first word is the account number.
Uint8List _holdedJournal(
  List<Receipt> receipts,
  DateFormat df,
  String Function(Receipt) account,
  String Function(Receipt) merchant,
  String Function(Receipt) cat,
  AccountMapping mapping,
  double? Function(Receipt) base,
) {
  final excel = Excel.createExcel();
  final name = excel.getDefaultSheet() ?? 'Sheet1';
  final s = excel[name];
  CellValue t(String v) => TextCellValue(v);
  CellValue n(double v) => DoubleCellValue(v);
  (String, String) split(String a) {
    final i = a.indexOf(' ');
    return i < 0 ? (a, a) : (a.substring(0, i), a.substring(i + 1));
  }

  s.appendRow([
    t('Número de asiento*'),
    t('Fecha*'),
    t('Nombre de la cuenta contable*'),
    t('Número de la cuenta contable*'),
    t('Debe*'),
    t('Haber*'),
    t('Descripción'),
    t('Tipo de asiento'),
  ]);
  var seq = 0;
  final pay = mapping.paymentAccount.isEmpty
      ? ExportFormat.holded.defaultPaymentAccount
      : mapping.paymentAccount;
  for (final r in receipts) {
    final v = base(r);
    if (v == null) continue;
    seq++;
    final d = df.format(r.purchaseDate);
    final desc = '${merchant(r)} · ${cat(r)}${inv(r)} · ${receiptRef(r)}';
    final (dn, dname) = split(account(r));
    final (cn, cname) = split(pay);
    s.appendRow([n(seq.toDouble()), t(d), t(dname), t(dn), n(v), n(0), t(desc), t('Apunte')]);
    s.appendRow([n(seq.toDouble()), t(d), t(cname), t(cn), n(0), n(v), t(desc), t('Apunte')]);
  }
  return Uint8List.fromList(excel.encode()!);
}

String toCsv(List<List<String>> rows) {
  String cell(String v) => v.contains(RegExp(r'[",\r\n]')) ? '"${v.replaceAll('"', '""')}"' : v;
  return '${rows.map((r) => r.map(cell).join(',')).join('\r\n')}\r\n';
}
