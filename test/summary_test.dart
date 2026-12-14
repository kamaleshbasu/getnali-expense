import 'package:expenses/data/db.dart';
import 'package:expenses/domain/summary.dart';
import 'package:expenses/services/fx_service.dart';
import 'package:flutter_test/flutter_test.dart';

Receipt r(String id, String cur, double total, {double tax = 0, String cat = 'dining', String status = 'accepted', DateTime? date}) =>
    Receipt(
      id: id,
      merchant: 'M$id',
      purchaseDate: date ?? DateTime(2026, 12, 5),
      currency: cur,
      subtotal: total - tax,
      taxTotal: tax,
      tip: 0,
      discount: 0,
      discountBeforeTax: false,
      total: total,
      categoryId: cat,
      source: 'camera',
      status: status,
      needsReview: false,
      createdAt: DateTime(2026, 12, 5),
      updatedAt: DateTime(2026, 12, 5),
    );

void main() {
  const perUsd = {'USD': 1.0, 'EUR': 0.9, 'INR': 90.0};

  test('convertWith uses USD cross rates', () {
    expect(convertWith(perUsd, 90, 'INR', 'USD'), closeTo(1, 1e-9));
    expect(convertWith(perUsd, 9, 'EUR', 'INR'), closeTo(900, 1e-9));
    expect(convertWith(perUsd, 5, 'XYZ', 'USD'), isNull);
    expect(convertWith(const {}, 5, 'USD', 'USD'), 5);
  });

  test('keeps per-currency subtotals and a base total', () {
    final s = summarise([
      r('1', 'USD', 10, tax: 1),
      r('2', 'EUR', 9, tax: 0.9, cat: 'groceries'),
      r('3', 'INR', 900),
      r('4', 'USD', 100, status: 'rejected'),
      r('5', 'XYZ', 50),
    ], baseCurrency: 'USD', perUsd: perUsd);

    expect(s.receiptCount, 4);
    expect(s.byCurrency['USD']!.total, 10);
    expect(s.byCurrency['EUR']!.total, 9);
    expect(s.byCurrency['INR']!.count, 1);
    expect(s.baseTotal, closeTo(10 + 10 + 10, 1e-9));
    expect(s.baseTax, closeTo(2, 1e-9));
    expect(s.unconverted, {'XYZ'});
    expect(s.baseByCategory['groceries'], closeTo(10, 1e-9));
    expect(s.isMultiCurrency, isTrue);
  });

  test('monthly trend buckets by month', () {
    final t = monthlyTrend([
      r('1', 'USD', 10, date: DateTime(2026, 11, 3)),
      r('2', 'USD', 5, date: DateTime(2026, 12, 3)),
      r('3', 'USD', 7, date: DateTime(2026, 1, 3)),
    ], end: DateTime(2026, 12), months: 3, baseCurrency: 'USD', perUsd: perUsd);
    expect(t.map((e) => e.value).toList(), [0, 10, 5]);
    expect(t.first.key, DateTime(2026, 10));
  });
}
