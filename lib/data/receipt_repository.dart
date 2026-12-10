import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/money.dart';
import '../domain/extracted_receipt.dart';
import 'db.dart';

class ReceiptWithDetails {
  ReceiptWithDetails(this.receipt, this.items, this.taxes);
  final Receipt receipt;
  final List<ReceiptItem> items;
  final List<TaxLine> taxes;
}

/// Who added a receipt and where it came from.
class ReceiptOrigin {
  const ReceiptOrigin({
    required this.source,
    this.uploadedByUserId,
    this.uploadedByEmail,
    this.submissionId,
    this.status = 'accepted',
  });
  final String source;
  final String? uploadedByUserId;
  final String? uploadedByEmail;
  final String? submissionId;
  final String status;

  /// The same origin for the [n]th receipt found in one shared file. Its
  /// submission id gets a "#n" suffix, since each submission id is unique.
  ReceiptOrigin part(int n) => ReceiptOrigin(
    source: source,
    uploadedByUserId: uploadedByUserId,
    uploadedByEmail: uploadedByEmail,
    submissionId: submissionId == null ? null : '$submissionId#$n',
    status: status,
  );
}

class ReceiptRepository {
  ReceiptRepository(this.db);
  final AppDatabase db;
  static const _uuid = Uuid();

  Stream<List<Category>> watchCategories() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm.asc(c.sortOrder)])).watch();

  Future<List<Category>> categories() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm.asc(c.sortOrder)])).get();

  Stream<List<Receipt>> watchReceipts({DateTime? from, DateTime? to, bool includeRejected = false}) {
    final q = db.select(db.receipts)
      ..where((r) {
        Expression<bool> e = const Constant(true);
        if (from != null) e = e & r.purchaseDate.isBiggerOrEqualValue(from);
        if (to != null) e = e & r.purchaseDate.isSmallerThanValue(to);
        if (!includeRejected) e = e & r.status.equals('accepted');
        return e;
      })
      ..orderBy([(r) => OrderingTerm.desc(r.purchaseDate), (r) => OrderingTerm.desc(r.createdAt)]);
    return q.watch();
  }

  Future<List<Receipt>> receiptsBetween(DateTime from, DateTime to) =>
      (db.select(db.receipts)
            ..where(
              (r) =>
                  r.purchaseDate.isBiggerOrEqualValue(from) &
                  r.purchaseDate.isSmallerThanValue(to) &
                  r.status.equals('accepted'),
            )
            ..orderBy([(r) => OrderingTerm.asc(r.purchaseDate)]))
          .get();

  Future<List<ReceiptItem>> itemsFor(Iterable<String> receiptIds) =>
      (db.select(db.receiptItems)
            ..where((i) => i.receiptId.isIn(receiptIds))
            ..orderBy([(i) => OrderingTerm.asc(i.sortOrder)]))
          .get();

  Stream<ReceiptWithDetails?> watchDetails(String id) {
    final r = (db.select(db.receipts)..where((t) => t.id.equals(id))).watchSingleOrNull();
    return r.asyncMap((receipt) async {
      if (receipt == null) return null;
      final items =
          await (db.select(db.receiptItems)
                ..where((i) => i.receiptId.equals(id))
                ..orderBy([(i) => OrderingTerm.asc(i.sortOrder)]))
              .get();
      final taxes = await (db.select(db.taxLines)..where((t) => t.receiptId.equals(id))).get();
      return ReceiptWithDetails(receipt, items, taxes);
    });
  }

  Future<Receipt?> byId(String id) =>
      (db.select(db.receipts)..where((r) => r.id.equals(id))).getSingleOrNull();

  Future<Receipt?> bySubmission(String submissionId) =>
      (db.select(db.receipts)..where((r) => r.submissionId.equals(submissionId))).getSingleOrNull();

  Future<String> storeFile(Uint8List bytes, String extension) async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'receipts'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final file = File(p.join(dir.path, '${_uuid.v4()}.$extension'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Possible duplicate: same merchant and date, total within 1%.
  Future<Receipt?> findDuplicate({
    required String merchant,
    required DateTime date,
    required double total,
    required String currency,
    String? excludeId,
  }) async {
    final day = DateTime(date.year, date.month, date.day);
    final candidates =
        await (db.select(db.receipts)..where(
              (r) =>
                  r.purchaseDate.isBiggerOrEqualValue(day) &
                  r.purchaseDate.isSmallerThanValue(day.add(const Duration(days: 1))) &
                  r.currency.equals(currency) &
                  r.status.equals('accepted'),
            ))
            .get();
    final m = _normalise(merchant);
    for (final c in candidates) {
      if (c.id == excludeId) continue;
      final sameMerchant = m.isEmpty || _normalise(c.merchant) == m;
      final closeTotal = (c.total - total).abs() <= (total.abs() * 0.01).clamp(0.01, 1e9);
      if (sameMerchant && closeTotal) return c;
    }
    return null;
  }

  static String _normalise(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Saves an LLM extraction as a new receipt and returns its id.
  Future<String> saveExtracted({
    required ExtractedReceipt x,
    required String baseCurrency,
    required ReceiptOrigin origin,
    required List<Category> categories,
    String? filePath,
    String? mimeType,
    String? provider,
    String? model,
    DateTime? fallbackDate,
    String? partNote,
  }) async {
    final id = _uuid.v4();
    final currency = x.currency.length == 3 ? x.currency : baseCurrency;
    final date = x.date ?? fallbackDate ?? DateTime.now();
    String? catId(String name) {
      final n = name.toLowerCase();
      for (final c in categories) {
        if (c.name.toLowerCase() == n) return c.id;
      }
      return null;
    }

    final issues = x.validate(hasFallbackDate: fallbackDate != null);
    final dup = await findDuplicate(merchant: x.merchant, date: date, total: x.total, currency: currency);
    final itemsSum = x.items.fold<double>(0, (s, i) => s + i.amount);

    await db.transaction(() async {
      await db
          .into(db.receipts)
          .insert(
            ReceiptsCompanion.insert(
              id: id,
              merchant: Value(x.merchant),
              purchaseDate: date,
              currency: currency,
              subtotal: Value(roundMoney(x.subtotal > 0 ? x.subtotal : itemsSum, currency)),
              taxTotal: Value(roundMoney(x.taxTotal, currency)),
              tip: Value(roundMoney(x.tip, currency)),
              discount: Value(roundMoney(x.discount, currency)),
              total: Value(roundMoney(x.total, currency)),
              categoryId: Value(catId(x.category) ?? 'other'),
              paymentMethod: Value(x.paymentMethod.isEmpty ? null : x.paymentMethod),
              imagePath: Value(filePath),
              mimeType: Value(mimeType),
              source: Value(origin.source),
              uploadedByUserId: Value(origin.uploadedByUserId),
              uploadedByEmail: Value(origin.uploadedByEmail),
              status: Value(origin.status),
              submissionId: Value(origin.submissionId),
              llmProvider: Value(provider),
              llmModel: Value(model),
              rawJson: Value(x.rawJson),
              needsReview: Value(issues.isNotEmpty || dup != null),
              duplicateOfId: Value(dup?.id),
              notes: Value([?partNote, ...issues].isEmpty ? null : [?partNote, ...issues].join('\n')),
            ),
          );
      var order = 0;
      for (final i in x.items) {
        await db
            .into(db.receiptItems)
            .insert(
              ReceiptItemsCompanion.insert(
                receiptId: id,
                name: i.name,
                quantity: Value(i.quantity == 0 ? 1 : i.quantity),
                unitPrice: Value(i.unitPrice == 0 ? null : i.unitPrice),
                amount: roundMoney(i.amount, currency),
                categoryId: Value(catId(i.category)),
                sortOrder: Value(order++),
              ),
            );
      }
      for (final t in x.taxes) {
        await db
            .into(db.taxLines)
            .insert(
              TaxLinesCompanion.insert(
                receiptId: id,
                label: t.label,
                ratePercent: Value(t.ratePercent == 0 ? null : t.ratePercent),
                amount: roundMoney(t.amount, currency),
              ),
            );
      }
    });
    return id;
  }

  Future<void> updateReceipt(String id, ReceiptsCompanion changes) => (db.update(
    db.receipts,
  )..where((r) => r.id.equals(id))).write(changes.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> updateItem(int id, ReceiptItemsCompanion changes) =>
      (db.update(db.receiptItems)..where((i) => i.id.equals(id))).write(changes);

  Future<void> deleteItem(int id) => (db.delete(db.receiptItems)..where((i) => i.id.equals(id))).go();

  Future<void> addItem(String receiptId, String name, double amount) => db
      .into(db.receiptItems)
      .insert(
        ReceiptItemsCompanion.insert(
          receiptId: receiptId,
          name: name,
          amount: amount,
          sortOrder: const Value(999),
        ),
      );

  /// Every receipt read from one shared file: "id", "id#2", "id#3"…
  Future<void> setStatusForSubmission(String submissionId, String status) =>
      (db.update(db.receipts)
            ..where((r) => r.submissionId.equals(submissionId) | r.submissionId.like('$submissionId#%')))
          .write(ReceiptsCompanion(status: Value(status), updatedAt: Value(DateTime.now())));

  Future<void> setStatus(String id, String status) =>
      updateReceipt(id, ReceiptsCompanion(status: Value(status)));

  Future<void> deleteReceipt(String id) async {
    final r = await (db.select(db.receipts)..where((t) => t.id.equals(id))).getSingleOrNull();
    await (db.delete(db.receipts)..where((t) => t.id.equals(id))).go();
    final path = r?.imagePath;
    if (path != null) {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    }
  }

  Future<void> upsertCategory(CategoriesCompanion c) => db.into(db.categories).insertOnConflictUpdate(c);

  Future<void> deleteCategory(String id) async {
    await (db.update(
      db.receipts,
    )..where((r) => r.categoryId.equals(id))).write(const ReceiptsCompanion(categoryId: Value('other')));
    await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
  }

  Future<void> wipe() async {
    await db.transaction(() async {
      for (final t in db.allTables) {
        await db.delete(t).go();
      }
    });
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'receipts'));
    if (dir.existsSync()) await dir.delete(recursive: true);
  }
}
