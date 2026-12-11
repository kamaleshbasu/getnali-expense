import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:expenses/data/db.dart';
import 'package:expenses/data/receipt_repository.dart';
import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/domain/summary.dart';
import 'package:expenses/services/extraction_service.dart';
import 'package:expenses/services/fx_service.dart';
import 'package:flutter_test/flutter_test.dart';

ExtractedReceipt eur(double total) => ExtractedReceipt.parse(jsonEncode({
      'is_receipt': true,
      'merchant': 'Carlos Davila',
      'date': '2026-12-10',
      'currency': 'EUR',
      'items': [],
      'subtotal': total,
      'taxes': [],
      'tip': 0,
      'discount': 0,
      'total': total,
      'payment_method': '',
      'category': 'Other',
      'confidence': 0.9,
      'notes': '',
    }));

void main() {
  late AppDatabase db;
  late ReceiptRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ReceiptRepository(db);
  });
  tearDown(() => db.close());

  group('exchange rate is frozen at entry', () {
    test('new receipt keeps the rate of the day it was entered', () async {
      var perUsd = {'USD': 1.0, 'EUR': 0.9, 'SGD': 1.26}; // 1 EUR = 1.4 SGD
      double? conv(double a, String f, String t) => convertWith(perUsd, a, f, t);
      final id = await repo.saveExtracted(
        x: eur(500),
        baseCurrency: 'SGD',
        origin: const ReceiptOrigin(source: 'camera'),
        categories: await repo.categories(),
        convert: conv,
      );
      final r = (await repo.byId(id))!;
      expect(r.fxBase, 'SGD');
      expect(r.fxRate, closeTo(1.4, 1e-9));

      // Rates move the next day: the receipt's SGD value does not.
      perUsd = {'USD': 1.0, 'EUR': 0.9, 'SGD': 1.35};
      final s = summarise([r], baseCurrency: 'SGD', perUsd: perUsd);
      expect(s.baseTotal, closeTo(700, 1e-6));
    });

    test('freezeRates fills old receipts once and carries them to a new base', () async {
      final id = await repo.saveExtracted(
        x: eur(100),
        baseCurrency: 'SGD',
        origin: const ReceiptOrigin(source: 'camera'),
        categories: await repo.categories(),
      );
      expect((await repo.byId(id))!.fxRate, isNull);

      var perUsd = {'USD': 1.0, 'EUR': 0.5, 'SGD': 1.0}; // 1 EUR = 2 SGD
      double? conv(double a, String f, String t) => convertWith(perUsd, a, f, t);
      expect(await repo.freezeRates('SGD', conv), 1);
      expect((await repo.byId(id))!.fxRate, closeTo(2, 1e-9));

      perUsd = {'USD': 1.0, 'EUR': 0.25, 'SGD': 1.0}; // rate doubles
      expect(await repo.freezeRates('SGD', conv), 0); // already frozen
      expect((await repo.byId(id))!.fxRate, closeTo(2, 1e-9));

      // New base USD: keep the frozen SGD value, carried at today's SGD->USD.
      expect(await repo.freezeRates('USD', conv), 1);
      final r = (await repo.byId(id))!;
      expect(r.fxBase, 'USD');
      expect(r.fxRate, closeTo(2, 1e-9));
    });

    test('changing the currency drops the frozen rate', () async {
      double? conv(double a, String f, String t) => convertWith(const {'USD': 1.0, 'EUR': 0.5, 'SGD': 1.0}, a, f, t);
      final id = await repo.saveExtracted(
        x: eur(10),
        baseCurrency: 'SGD',
        origin: const ReceiptOrigin(source: 'camera'),
        categories: await repo.categories(),
        convert: conv,
      );
      await repo.updateReceipt(id, const ReceiptsCompanion(currency: Value('USD')));
      expect((await repo.byId(id))!.fxRate, isNull);
    });
  });

  test('approving or rejecting stamps the time', () async {
    final id = await repo.saveExtracted(
      x: eur(10),
      baseCurrency: 'EUR',
      origin: const ReceiptOrigin(source: 'invitee', uploadedByEmail: 'a@b.co', submissionId: 's1'),
      categories: await repo.categories(),
    );
    expect((await repo.byId(id))!.decidedAt, isNull);
    await repo.setStatusForSubmission('s1', 'rejected');
    final r = (await repo.byId(id))!;
    expect(r.status, 'rejected');
    expect(r.decidedAt, isNotNull);
  });

  test('images keep more detail but stay within limits', () {
    expect(shrinkSize(1000, 800), (1000, 800)); // never upscales
    final (w, h) = shrinkSize(1080, 4000); // long receipt
    expect(h, lessThanOrEqualTo(shrinkMaxEdge));
    expect(w * h, lessThanOrEqualTo(shrinkMaxPixels + 5000));
    expect(w, greaterThan(600)); // was 432 with the old 1600px cap
    final (w2, h2) = shrinkSize(4032, 3024); // 12 MP photo
    expect(w2 * h2, lessThanOrEqualTo(shrinkMaxPixels + 5000));
  });

  test('prompt treats subsidies and vouchers as discounts', () {
    final p = extractionPrompt(categoryNames: const ['Health'], baseCurrency: 'SGD');
    expect(p, contains('CHAS'));
    expect(p, contains('CDC vouchers'));
    expect(p, contains('total 33.82'));
  });
}
