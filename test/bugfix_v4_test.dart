// 13 Dec 2026 bug report: discount before tax, invoice number, per-account
// databases, backup and restore.
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:expenses/data/db.dart';
import 'package:expenses/data/receipt_repository.dart';
import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/providers.dart';
import 'package:expenses/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The BF Lunch receipt from the report: $85 of items, $8.10 off before a
/// 10% service charge and 9% GST, $92.20 paid.
Map<String, dynamic> bfLunch({double subtotal = 76.90, String timing = 'before_tax', String inv = ''}) => {
      'kind': 'receipt',
      'merchant': 'BF Lunch',
      'date': '2026-12-11',
      'currency': 'SGD',
      'items': [
        {'name': 'BFLunch Adult Mon-Fri', 'quantity': 2, 'unit_price': 35, 'amount': 70, 'category': 'Dining'},
        {'name': 'BFLunch Child Mon-Fri', 'quantity': 1, 'unit_price': 15, 'amount': 15, 'category': 'Dining'},
      ],
      'subtotal': subtotal,
      'taxes': [
        {'label': 'Service Charge 10%', 'rate_percent': 10, 'amount': 7.69},
        {'label': 'GST 9%', 'rate_percent': 9, 'amount': 7.61},
      ],
      'tip': 0,
      'discount': 8.10,
      'discount_timing': timing,
      'invoice_number': inv,
      'total': 92.20,
      'payment_method': '',
      'category': 'Dining',
      'confidence': 0.9,
      'notes': '',
    };

ExtractedReceipt parse(Map<String, dynamic> m) => ExtractedReceipt.parse(jsonEncode({'receipts': [m]}));

void main() {
  group('discount before tax', () {
    test('reads discount_timing and invoice_number', () {
      final x = parse(bfLunch(inv: 'A-1029'));
      expect(x.discountBeforeTax, isTrue);
      expect(x.invoiceNumber, 'A-1029');
      expect(parse(bfLunch(timing: 'after_tax')).discountBeforeTax, isFalse);
    });

    test('subtotal printed after the discount: no false warnings', () {
      expect(parse(bfLunch()).validate(), isEmpty);
    });

    test('subtotal printed before the discount: no false warnings', () {
      expect(parse(bfLunch(subtotal: 85)).validate(), isEmpty);
    });

    test('a real mismatch is still flagged', () {
      final m = bfLunch()..['total'] = 120.0;
      expect(parse(m).validate(), contains(contains("don't add up")));
    });

    test('schema and prompt ask for both fields', () {
      final schema = jsonEncode(receiptJsonSchema(['Dining']));
      expect(schema, contains('discount_timing'));
      expect(schema, contains('invoice_number'));
      final prompt = extractionPrompt(categoryNames: ['Dining'], baseCurrency: 'SGD');
      expect(prompt, contains('before_tax'));
      expect(prompt, contains('invoice_number'));
    });
  });

  group('repository', () {
    late AppDatabase db;
    late ReceiptRepository repo;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = ReceiptRepository(db);
    });
    tearDown(() => db.close());

    Future<String> save(Map<String, dynamic> m) async => repo.saveExtracted(
          x: parse(m),
          baseCurrency: 'SGD',
          origin: const ReceiptOrigin(source: 'camera'),
          categories: await db.select(db.categories).get(),
        );

    test('stores invoice number and discount timing', () async {
      final id = await save(bfLunch(inv: 'A-1029'));
      final r = (await repo.byId(id))!;
      expect(r.invoiceNumber, 'A-1029');
      expect(r.discountBeforeTax, isTrue);
      expect(r.needsReview, isFalse);
    });

    test('same merchant and invoice number is a duplicate on any date', () async {
      final first = await save(bfLunch(inv: 'A-1029'));
      final again = bfLunch(inv: 'A 1029')..['date'] = '2026-12-12';
      final id = await save(again);
      expect((await repo.byId(id))!.duplicateOfId, first);
    });

    test('different invoice numbers are not duplicates, even with the same total', () async {
      await save(bfLunch(inv: 'A-1029'));
      final id = await save(bfLunch(inv: 'A-1030'));
      expect((await repo.byId(id))!.duplicateOfId, isNull);
    });
  });

  group('backup', () {
    test('restore adds receipts with items, taxes and images, once', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final src = AppDatabase(NativeDatabase.memory());
      final repo = ReceiptRepository(src);
      final id = await repo.saveExtracted(
        x: parse(bfLunch(inv: 'A-1029')),
        baseCurrency: 'SGD',
        origin: const ReceiptOrigin(source: 'camera'),
        categories: await src.select(src.categories).get(),
        filePath: '/phone/receipts/x.jpg',
      );
      final snap = jsonDecode(jsonEncode(await BackupService(src, prefs).snapshot())) as Map<String, dynamic>;
      expect((snap['receipts'] as List).single['image'], 'images/$id.jpg');

      final dst = AppDatabase(NativeDatabase.memory());
      final svc = BackupService(dst, prefs);
      final stored = <String>[];
      Future<String> store(Uint8List b, String ext) async {
        stored.add(ext);
        return '/new/phone/$ext';
      }

      final r1 = await svc.restoreSnapshot(snap, readImage: (_) => Uint8List(3), storeImage: store);
      expect(r1.added, 1);
      final back = (await ReceiptRepository(dst).byId(id))!;
      expect(back.invoiceNumber, 'A-1029');
      expect(back.imagePath, '/new/phone/jpg');
      expect(await dst.select(dst.receiptItems).get(), hasLength(2));
      expect(await dst.select(dst.taxLines).get(), hasLength(2));

      final r2 = await svc.restoreSnapshot(snap, readImage: (_) => Uint8List(3), storeImage: store);
      expect(r2.added, 0);
      expect(r2.skipped, 1);
      expect(await dst.select(dst.receiptItems).get(), hasLength(2));
      await src.close();
      await dst.close();
    });

    test('rejects files that are not backups', () async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      final svc = BackupService(db, await SharedPreferences.getInstance());
      expect(
        () => svc.restoreSnapshot({'format': 'something'}, readImage: (_) => null),
        throwsFormatException,
      );
      await db.close();
    });

    test('reminder is due with receipts and no backup in 30 days', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final svc = BackupService(db, prefs);
      expect(await svc.isDue(), isFalse); // nothing to lose yet
      await ReceiptRepository(db).saveExtracted(
        x: parse(bfLunch()),
        baseCurrency: 'SGD',
        origin: const ReceiptOrigin(source: 'camera'),
        categories: await db.select(db.categories).get(),
      );
      expect(await svc.isDue(), isTrue);
      await svc.markBackedUp(DateTime.now().subtract(const Duration(days: 3)));
      expect(await svc.isDue(), isFalse);
      await svc.markBackedUp(DateTime.now().subtract(const Duration(days: 31)));
      expect(await svc.isDue(), isTrue);
      await db.close();
    });
  });

  group('one database per account', () {
    test('first account keeps the existing database; others get their own', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(dbNameFor(prefs, 'user-a'), 'expenses');
      expect(dbNameFor(prefs, 'user-a'), 'expenses');
      expect(dbNameFor(prefs, 'user-b'), 'expenses_user-b');
      expect(dbNameFor(prefs, 'local'), 'expenses_local');
    });

    test('using the app without an account, then signing in, keeps the receipts', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(dbNameFor(prefs, 'local'), 'expenses');
      expect(dbNameFor(prefs, 'user-a'), 'expenses');
      expect(dbNameFor(prefs, 'user-b'), 'expenses_user-b');
    });
  });
}
