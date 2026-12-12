import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/db.dart';
import '../data/settings_store.dart';

/// Exchange rates from ExchangeRate-API's open endpoint (no key, 160+ currencies).
/// Attribution is required: show "Rates by Exchange Rate API" where rates appear.
/// Rates are cached in SQLite and refreshed at most once an hour.
class FxService {
  FxService(this._db, this._settings, {http.Client? client})
      : _http = client ?? http.Client();

  final AppDatabase _db;
  final SettingsStore _settings;
  final http.Client _http;

  static final _endpoint = Uri.parse('https://open.er-api.com/v6/latest/USD');
  static const refreshEvery = Duration(hours: 1);
  static const attribution = 'Rates by Exchange Rate API (exchangerate-api.com)';

  Map<String, double> _cache = {};
  DateTime? lastUpdated;

  Future<void> init() async {
    final rows = await _db.select(_db.fxRates).get();
    _cache = {for (final r in rows) r.currency: r.perUsd};
    lastUpdated = _settings.lastFxFetch;
  }

  bool get isStale =>
      lastUpdated == null || DateTime.now().difference(lastUpdated!) > refreshEvery;

  /// Fetches new rates if the cache is older than an hour. Never throws.
  Future<bool> refreshIfStale({bool force = false}) async {
    if (!force && !isStale && _cache.isNotEmpty) return false;
    try {
      final res = await _http.get(_endpoint).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return false;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (json['result'] != 'success') return false;
      final rates = (json['rates'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toDouble()));
      final now = DateTime.now();
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(
          _db.fxRates,
          rates.entries.map(
            (e) => FxRatesCompanion.insert(currency: e.key, perUsd: e.value, fetchedAt: now),
          ),
        );
      });
      _cache = rates;
      lastUpdated = now;
      await _settings.setLastFxFetch(now);
      return true;
    } catch (_) {
      return false;
    }
  }

  bool canConvert(String from, String to) =>
      from == to || (_cache.containsKey(from) && _cache.containsKey(to));

  /// Converts [amount] from one currency to another. Null when a rate is missing.
  double? convert(double amount, String from, String to) {
    if (from == to) return amount;
    final f = _cache[from];
    final t = _cache[to];
    if (f == null || t == null || f == 0) return null;
    return amount / f * t;
  }

  Map<String, double> get rates => Map.unmodifiable(_cache);
}

/// Pure helper for tests and the dashboard.
double? convertWith(Map<String, double> perUsd, double amount, String from, String to) {
  if (from == to) return amount;
  final f = perUsd[from];
  final t = perUsd[to];
  if (f == null || t == null || f == 0) return null;
  return amount / f * t;
}

/// [amount] of receipt [r] in [base]. Uses the rate frozen when the receipt was
/// entered, so a EUR receipt keeps the SGD value it had that day. Falls back to
/// today's rate only for receipts that have no frozen rate yet.
double? receiptToBase(Receipt r, double amount, String base, Map<String, double> perUsd) {
  if (r.currency == base) return amount;
  if (r.fxRate != null && r.fxBase == base) return amount * r.fxRate!;
  return convertWith(perUsd, amount, r.currency, base);
}

/// Starts an hourly refresh loop while the app is running.
Timer startFxTimer(FxService fx) {
  unawaited(fx.refreshIfStale());
  return Timer.periodic(FxService.refreshEvery, (_) => fx.refreshIfStale());
}
