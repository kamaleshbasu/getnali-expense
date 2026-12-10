import 'dart:convert';
import 'dart:typed_data';

import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/services/capture_date.dart';
import 'package:expenses/services/llm/key_check.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> entry({
  String kind = 'receipt',
  String merchant = 'Shop',
  String date = '2026-11-16',
  double total = 10,
  List<Map<String, dynamic>> items = const [],
}) =>
    {
      'kind': kind,
      'merchant': merchant,
      'date': date,
      'currency': 'SGD',
      'items': items,
      'subtotal': total,
      'taxes': <Map<String, dynamic>>[],
      'tip': 0,
      'discount': 0,
      'total': total,
      'payment_method': '',
      'category': 'Other',
      'confidence': 0.9,
      'notes': '',
    };

void main() {
  group('several receipts in one file', () {
    test('parseAll returns every entry with its own raw JSON', () {
      final all = ExtractedReceipt.parseAll(jsonEncode({
        'receipts': [entry(merchant: 'A', total: 5), entry(merchant: 'B', total: 7)],
      }));
      expect(all.map((x) => x.merchant), ['A', 'B']);
      expect(jsonDecode(all[1].rawJson)['merchant'], 'B');
    });

    test('older single-object responses still parse', () {
      final m = entry()..remove('kind');
      m['is_receipt'] = true;
      expect(ExtractedReceipt.parseAll(jsonEncode(m)), hasLength(1));
    });

    test('schema wraps one receipt in a receipts array', () {
      final s = receiptJsonSchema(['Other']);
      expect(s['required'], ['receipts']);
      final one = (s['properties'] as Map)['receipts']['items'] as Map;
      expect((one['properties'] as Map)['kind']['enum'], contains('payment'));
    });

    test('prompt no longer merges pages into one receipt', () {
      final p = extractionPrompt(categoryNames: ['Other'], baseCurrency: 'SGD');
      expect(p, isNot(contains('they are one receipt')));
      expect(p, contains('one entry in "receipts" per separate receipt'));
      expect(p, contains('PayNow'));
    });
  });

  group('payment screenshots', () {
    test('a payment with no items or date is accepted with a clear warning', () {
      final x = ExtractedReceipt.parse(jsonEncode({
        'receipts': [entry(kind: 'payment', merchant: 'Carlos Devila', date: '', total: 500)],
      }));
      expect(x.isPayment, isTrue);
      final issues = x.validate(hasFallbackDate: true);
      expect(issues, ['No date printed. Using the date the image was taken.']);
    });
  });

  group('capture date', () {
    final now = DateTime(2026, 12, 10, 18);
    test('reads the date from a screenshot file name', () {
      expect(
        captureDate(bytes: Uint8List(0), fileName: 'Screenshot_20261116-184700.png', now: now),
        DateTime(2026, 11, 16),
      );
      expect(captureDate(bytes: Uint8List(0), fileName: 'PXL_20261201_101010.jpg', now: now),
          DateTime(2026, 12, 1));
    });

    test('ignores a file time that is just the copy time', () {
      expect(captureDate(bytes: Uint8List(0), fileName: 'scaled_123.jpg', lastModified: now, now: now), isNull);
      expect(
        captureDate(bytes: Uint8List(0), lastModified: DateTime(2026, 11, 2, 9), now: now),
        DateTime(2026, 11, 2),
      );
    });

    test('rejects future dates', () {
      expect(captureDate(bytes: Uint8List(0), fileName: 'IMG_20271201.jpg', now: now), isNull);
    });
  });

  test('saved keys are masked', () {
    expect(maskKey('sk-ant-api03-abcdefghijklmnop1234'), 'sk-ant-…1234');
    expect(maskKey('sk-proj-abcdefghijklmnopwxyz'), 'sk-proj-…wxyz');
    expect(maskKey('short'), '••••');
  });
}
