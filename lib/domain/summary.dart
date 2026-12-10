import '../data/db.dart';
import '../services/fx_service.dart';

class CurrencySubtotal {
  CurrencySubtotal(this.currency);
  final String currency;
  double total = 0;
  double tax = 0;
  int count = 0;
}

/// One month (or any range) of spending.
class SpendSummary {
  SpendSummary({required this.baseCurrency});

  final String baseCurrency;

  /// Subtotals in each receipt's own currency.
  final Map<String, CurrencySubtotal> byCurrency = {};

  /// Totals converted to the base currency.
  double baseTotal = 0;
  double baseTax = 0;
  final Map<String, double> baseByCategory = {};
  final Map<String, double> baseByMerchant = {};

  /// Currencies with no exchange rate yet; excluded from base totals.
  final Set<String> unconverted = {};
  int receiptCount = 0;

  bool get isMultiCurrency => byCurrency.length > 1 ||
      (byCurrency.length == 1 && byCurrency.keys.first != baseCurrency);
}

SpendSummary summarise(
  Iterable<Receipt> receipts, {
  required String baseCurrency,
  required Map<String, double> perUsd,
}) {
  final s = SpendSummary(baseCurrency: baseCurrency);
  for (final r in receipts) {
    if (r.status != 'accepted') continue;
    s.receiptCount++;
    final sub = s.byCurrency.putIfAbsent(r.currency, () => CurrencySubtotal(r.currency));
    sub.total += r.total;
    sub.tax += r.taxTotal;
    sub.count++;

    final total = convertWith(perUsd, r.total, r.currency, baseCurrency);
    final tax = convertWith(perUsd, r.taxTotal, r.currency, baseCurrency);
    if (total == null || tax == null) {
      s.unconverted.add(r.currency);
      continue;
    }
    s.baseTotal += total;
    s.baseTax += tax;
    final cat = r.categoryId ?? 'other';
    s.baseByCategory[cat] = (s.baseByCategory[cat] ?? 0) + total;
    final m = r.merchant.isEmpty ? 'Unknown' : r.merchant;
    s.baseByMerchant[m] = (s.baseByMerchant[m] ?? 0) + total;
  }
  return s;
}

/// Base-currency totals for each of the last [months] months ending at [end].
List<MapEntry<DateTime, double>> monthlyTrend(
  Iterable<Receipt> receipts, {
  required DateTime end,
  required int months,
  required String baseCurrency,
  required Map<String, double> perUsd,
}) {
  final buckets = <DateTime, double>{};
  for (var i = months - 1; i >= 0; i--) {
    buckets[DateTime(end.year, end.month - i)] = 0;
  }
  for (final r in receipts) {
    if (r.status != 'accepted') continue;
    final key = DateTime(r.purchaseDate.year, r.purchaseDate.month);
    if (!buckets.containsKey(key)) continue;
    final v = convertWith(perUsd, r.total, r.currency, baseCurrency);
    if (v != null) buckets[key] = buckets[key]! + v;
  }
  return buckets.entries.toList();
}
