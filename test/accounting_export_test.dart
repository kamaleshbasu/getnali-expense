import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:expenses/data/db.dart';
import 'package:expenses/services/export/accounting_export.dart';
import 'package:flutter_test/flutter_test.dart';

Receipt r(String id, String cur, double total, {double tax = 0, String merchant = 'Café, "Luna"'}) => Receipt(
      id: id,
      merchant: merchant,
      purchaseDate: DateTime(2026, 12, 5),
      currency: cur,
      subtotal: total - tax,
      taxTotal: tax,
      tip: 0,
      discount: 0,
      discountBeforeTax: false,
      total: total,
      categoryId: 'dining',
      source: 'camera',
      status: 'accepted',
      needsReview: false,
      createdAt: DateTime(2026, 12, 5),
      updatedAt: DateTime(2026, 12, 5),
    );

void main() {
  const perUsd = {'USD': 1.0, 'EUR': 0.9};
  final receipts = [
    r('aaaabbbb-cccc-dddd-eeee-ffff00001111', 'USD', 11, tax: 1),
    r('12345678-cccc-dddd-eeee-ffff00001111', 'XYZ', 5),
  ];
  const names = {'dining': 'Dining'};

  List<String> lines(AccountingFile f) => const LineSplitter().convert(utf8.decode(f.bytes));

  AccountingFile build(ExportFormat f, [AccountMapping? m]) => buildAccountingFile(
        format: f,
        receipts: receipts,
        categoryNames: names,
        mapping: m ?? AccountMapping.defaults(f),
        baseCurrency: 'EUR',
        perUsd: perUsd,
      );

  test('reference is stable and short', () {
    expect(receiptRef(receipts.first), 'R-AAAABBBB');
  });

  test('Xero bills keep the original currency and mapped account', () {
    final out = build(
      ExportFormat.xero,
      AccountMapping.defaults(ExportFormat.xero).copyWith(categoryAccounts: {'dining': '420'}),
    );
    final l = lines(out);
    expect(l.first, startsWith('*ContactName,'));
    expect(l, hasLength(3));
    expect(l[1], contains('"Café, ""Luna"""'));
    expect(l[1], contains(',R-AAAABBBB,05/12/2026,05/12/2026,11.00,'));
    expect(l[1], contains(',1,10.00,420,Tax on Purchases,1.00,'));
    expect(l[1], endsWith(',USD'));
  });

  test('QuickBooks converts to base, money out negative, skips unknown rates', () {
    final out = build(ExportFormat.quickbooks);
    final l = lines(out);
    expect(l.first, 'Date,Description,Amount');
    expect(l, hasLength(2));
    expect(l[1], startsWith('12/05/2026,'));
    expect(l[1], endsWith(',-9.90'));
    expect(out.skipped, 1);
  });

  test('Sage and Zoho headers', () {
    expect(lines(build(ExportFormat.sage)).first, 'Date,Reference,Description,Amount');
    final z = lines(build(ExportFormat.zoho));
    expect(z.first, startsWith('Expense Date,Expense Account,Paid Through,Vendor,Reference#'));
    expect(z[1], contains(',Dining,Petty Cash,'));
  });

  test('Holded journal balances debit and credit', () {
    final out = build(ExportFormat.holded);
    final sheet = Excel.decodeBytes(out.bytes).tables.values.first;
    expect(sheet.rows, hasLength(3));
    double num(Data? d) => switch (d?.value) {
          DoubleCellValue(:final value) => value,
          IntCellValue(:final value) => value.toDouble(),
          _ => 0,
        };
    String txt(Data? d) => d?.value.toString() ?? '';
    expect(txt(sheet.rows[1][3]), '62900000');
    expect(num(sheet.rows[1][4]), closeTo(9.9, 1e-9));
    expect(txt(sheet.rows[2][3]), '57000000');
    expect(num(sheet.rows[2][5]), closeTo(9.9, 1e-9));
  });

  test('mapping round-trips through JSON', () {
    final m = AccountMapping.defaults(ExportFormat.alegra).copyWith(categoryAccounts: {'dining': '5135'});
    final back = AccountMapping.fromJson(ExportFormat.alegra, m.toJson());
    expect(back.categoryAccounts['dining'], '5135');
    expect(back.paymentAccount, 'Caja general');
  });
}
