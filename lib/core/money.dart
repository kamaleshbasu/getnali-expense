import 'package:intl/intl.dart';

/// Decimal places per ISO 4217 code, for the few that differ from 2.
const _minorUnits = <String, int>{
  'JPY': 0, 'KRW': 0, 'VND': 0, 'CLP': 0, 'ISK': 0, 'UGX': 0, 'XAF': 0, 'XOF': 0,
  'IDR': 0, 'PYG': 0, 'RWF': 0, 'KMF': 0, 'GNF': 0, 'DJF': 0, 'VUV': 0, 'XPF': 0,
  'BHD': 3, 'KWD': 3, 'OMR': 3, 'JOD': 3, 'TND': 3, 'LYD': 3, 'IQD': 3,
};

int minorUnits(String currency) => _minorUnits[currency.toUpperCase()] ?? 2;

double roundMoney(double value, String currency) {
  final digits = minorUnits(currency);
  final f = digits == 0 ? 1 : (digits == 3 ? 1000 : 100);
  return (value * f).roundToDouble() / f;
}

String formatMoney(double value, String currency, {bool compact = false}) {
  final code = currency.toUpperCase();
  if (compact) {
    return NumberFormat.compactSimpleCurrency(name: code).format(value);
  }
  return NumberFormat.simpleCurrency(name: code, decimalDigits: minorUnits(code))
      .format(value);
}

/// Common currencies shown first in pickers. Any ISO code can be typed.
const commonCurrencies = [
  'USD', 'EUR', 'GBP', 'INR', 'SGD', 'AUD', 'CAD', 'NZD', 'JPY', 'CNY', 'HKD',
  'AED', 'SAR', 'CHF', 'SEK', 'NOK', 'DKK', 'MYR', 'THB', 'IDR', 'PHP', 'ZAR',
  'BRL', 'MXN', 'KRW',
];
