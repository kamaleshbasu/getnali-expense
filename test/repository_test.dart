import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:expenses/data/db.dart';
import 'package:expenses/data/receipt_repository.dart';
import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/services/archive_service.dart';
import 'package:expenses/services/export/xlsx_export.dart';
import 'package:flutter_test/flutter_test.dart';

ExtractedReceipt x({String merchant = 'Cafe Uno', double total = 12.5, String cur = 'EUR'}) =>
    ExtractedReceipt.parse(jsonEncode({
      'is_receipt': true,
      'merchant': merchant,
      'date': '2026-12-02',
      'currency': cur,
      'items': [
        {'name': 'Latte', 'quantity': 1, 'unit_price': 0, 'amount': total, 'category': 'Dining'},
      ],
      'subtotal': total,
      'taxes': [],
      'tip': 0,
      'discount': 0,
      'total': total,
      'payment_method': '',
      'category': 'Dining',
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

  test('seeds default categories', () async {
    final cats = await repo.categories();
    expect(cats.map((c) => c.id), contains('groceries'));
    expect(cats, hasLength(10));
  });

  test('saves extraction with items, origin and category', () async {
    final cats = await repo.categories();
    final id = await repo.saveExtracted(
      x: x(),
      baseCurrency: 'USD',
      origin: const ReceiptOrigin(
        source: 'invitee',
        uploadedByUserId: 'u2',
        uploadedByEmail: 'friend@example.com',
        submissionId: 's1',
      ),
      categories: cats,
    );
    final d = await repo.watchDetails(id).first;
    expect(d!.receipt.categoryId, 'dining');
    expect(d.receipt.uploadedByEmail, 'friend@example.com');
    expect(d.receipt.currency, 'EUR');
    expect(d.items.single.name, 'Latte');
    expect(d.receipt.needsReview, isFalse);
    expect((await repo.bySubmission('s1'))!.id, id);
  });

  test('flags a likely duplicate', () async {
    final cats = await repo.categories();
    final first = await repo.saveExtracted(
        x: x(), baseCurrency: 'USD', origin: const ReceiptOrigin(source: 'camera'), categories: cats);
    final second = await repo.saveExtracted(
        x: x(merchant: 'CAFE UNO!'), baseCurrency: 'USD', origin: const ReceiptOrigin(source: 'camera'), categories: cats);
    final d = await repo.watchDetails(second).first;
    expect(d!.receipt.duplicateOfId, first);
    expect(d.receipt.needsReview, isTrue);

    final third = await repo.saveExtracted(
        x: x(total: 40), baseCurrency: 'USD', origin: const ReceiptOrigin(source: 'camera'), categories: cats);
    expect((await repo.watchDetails(third).first)!.receipt.duplicateOfId, isNull);
  });

  test('rejected receipts are left out of ranges', () async {
    final cats = await repo.categories();
    final id = await repo.saveExtracted(
        x: x(), baseCurrency: 'USD', origin: const ReceiptOrigin(source: 'camera'), categories: cats);
    await repo.setStatus(id, 'rejected');
    final list = await repo.receiptsBetween(DateTime(2026, 12), DateTime(2027));
    expect(list, isEmpty);
  });

  test('workbook has the four sheets and converted totals', () async {
    final cats = await repo.categories();
    await repo.saveExtracted(
        x: x(), baseCurrency: 'USD', origin: const ReceiptOrigin(source: 'camera'), categories: cats);
    await repo.saveExtracted(
        x: x(merchant: 'Shop', total: 20, cur: 'USD'), baseCurrency: 'USD',
        origin: const ReceiptOrigin(source: 'camera'), categories: cats);
    final receipts = await repo.receiptsBetween(DateTime(2026, 12), DateTime(2027));
    final items = await repo.itemsFor(receipts.map((r) => r.id));
    final Uint8List bytes = buildWorkbook(
      receipts: receipts,
      items: items,
      categoryNames: {for (final c in cats) c.id: c.name},
      baseCurrency: 'USD',
      perUsd: const {'USD': 1, 'EUR': 0.5},
    );
    final book = Excel.decodeBytes(bytes);
    expect(book.tables.keys, containsAll(['Receipts', 'Items', 'By month', 'By category']));
    expect(book.tables['Receipts']!.maxRows, 3);
    final month = book.tables['By month']!;
    final v = month.rows[1][3]!.value;
    final n = v is DoubleCellValue ? v.value : (v as IntCellValue).value.toDouble();
    expect(n, closeTo(25 + 20, 1e-9));
  });

  test('archive bookkeeping moves receipts between phone and cloud lists', () async {
    final cats = await repo.categories();
    final id = await repo.saveExtracted(
        x: x(), baseCurrency: 'USD', origin: const ReceiptOrigin(source: 'camera'),
        categories: cats, filePath: '/nonexistent/a.jpg', mimeType: 'image/jpeg');
    final from = DateTime(2026, 12), to = DateTime(2027);
    expect(await repo.withImagesBetween(from, to), hasLength(1));
    await repo.markArchived(id, 'u/2026-12/$id.jpg');
    expect(await repo.withImagesBetween(from, to), isEmpty);
    final off = await repo.archivedOffPhoneBetween(from, to);
    expect(off.single.archiveKey, 'u/2026-12/$id.jpg');
    await repo.markRestored(id, '/tmp/b.jpg');
    expect(await repo.archivedOffPhoneBetween(from, to), isEmpty);
    expect((await repo.withImagesBetween(from, to)).single.imagePath, '/tmp/b.jpg');
  });

  test('several receipts from one shared file share status and fall back to the photo date', () async {
    final cats = await repo.categories();
    const origin = ReceiptOrigin(source: 'invitee', submissionId: 's9');
    final undated = ExtractedReceipt.parse(jsonEncode({
      ...jsonDecode(x(merchant: 'Wise').rawJson) as Map<String, dynamic>,
      'date': '',
    }));
    final a = await repo.saveExtracted(
        x: x(merchant: 'A'), baseCurrency: 'EUR', origin: origin, categories: cats);
    final b = await repo.saveExtracted(
      x: undated,
      baseCurrency: 'EUR',
      origin: origin.part(2),
      categories: cats,
      fallbackDate: DateTime(2026, 11, 16),
      partNote: 'Receipt 2 of 2 in this file.',
    );
    final rb = (await repo.byId(b))!;
    expect(rb.submissionId, 's9#2');
    expect(rb.purchaseDate, DateTime(2026, 11, 16));
    expect(rb.notes, contains('Receipt 2 of 2'));
    expect(rb.notes, contains('Using the date the image was taken'));

    await repo.setStatusForSubmission('s9', 'rejected');
    expect((await repo.byId(a))!.status, 'rejected');
    expect((await repo.byId(b))!.status, 'rejected');
  });
}
