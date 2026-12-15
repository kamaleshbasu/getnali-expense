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
  ReceiptRepository(this.db, {this.onDeleted});
  final AppDatabase db;

  /// Told about each deleted receipt, so Cloud sync can delete it elsewhere.
  final void Function(String id)? onDeleted;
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
    String? invoiceNumber,
    String? excludeId,
  }) async {
    final inv = _normalise(invoiceNumber ?? '');
    final m = _normalise(merchant);
    // Same merchant and same invoice number is a duplicate on any date.
    if (inv.isNotEmpty) {
      final same = await (db.select(db.receipts)
            ..where((r) => r.status.equals('accepted') & r.invoiceNumber.isNotNull()))
          .get();
      for (final c in same) {
        if (c.id == excludeId) continue;
        if (_normalise(c.invoiceNumber!) == inv && (m.isEmpty || _normalise(c.merchant) == m)) return c;
      }
    }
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
    for (final c in candidates) {
      if (c.id == excludeId) continue;
      // Two different invoice numbers are two different receipts.
      final cInv = _normalise(c.invoiceNumber ?? '');
      if (inv.isNotEmpty && cInv.isNotEmpty && cInv != inv) continue;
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
    double? Function(double amount, String from, String to)? convert,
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
    final dup = await findDuplicate(
      merchant: x.merchant,
      date: date,
      total: x.total,
      currency: currency,
      invoiceNumber: x.invoiceNumber,
    );
    final itemsSum = x.items.fold<double>(0, (s, i) => s + i.amount);
    // Freeze today's rate so the base-currency value never drifts.
    final fxRate = currency == baseCurrency ? 1.0 : convert?.call(1, currency, baseCurrency);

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
              discountBeforeTax: Value(x.discountBeforeTax && x.discount > 0),
              invoiceNumber: Value(x.invoiceNumber.isEmpty ? null : x.invoiceNumber),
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
              fxRate: Value(fxRate),
              fxBase: Value(fxRate == null ? null : baseCurrency),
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

  /// A new currency drops the frozen rate; [freezeRates] sets a fresh one.
  Future<void> updateReceipt(String id, ReceiptsCompanion changes) {
    var c = changes.copyWith(updatedAt: Value(DateTime.now()));
    if (changes.currency.present) c = c.copyWith(fxRate: const Value(null), fxBase: const Value(null));
    return (db.update(db.receipts)..where((r) => r.id.equals(id))).write(c);
  }

  /// Gives every receipt a frozen rate into [base]. Receipts with no rate get
  /// today's (once). Receipts frozen into an older base currency keep their
  /// frozen value, carried across at today's cross rate. Returns how many changed.
  Future<int> freezeRates(String base, double? Function(double amount, String from, String to) convert) async {
    final rows =
        await (db.select(db.receipts)..where((r) => r.fxRate.isNull() | r.fxBase.isNotValue(base))).get();
    var n = 0;
    for (final r in rows) {
      double? rate;
      if (r.currency == base) {
        rate = 1;
      } else if (r.fxRate != null && r.fxBase != null) {
        final cross = convert(1, r.fxBase!, base);
        rate = cross == null ? null : r.fxRate! * cross;
      } else {
        rate = convert(1, r.currency, base);
      }
      if (rate == null) continue;
      await (db.update(db.receipts)..where((t) => t.id.equals(r.id)))
          .write(ReceiptsCompanion(fxRate: Value(rate), fxBase: Value(base)));
      n++;
    }
    return n;
  }

  // Item edits mark their receipt as changed, so Cloud sync picks them up.
  Future<void> _touchItem(int itemId) async {
    final i = await (db.select(db.receiptItems)..where((t) => t.id.equals(itemId))).getSingleOrNull();
    if (i != null) await _touch(i.receiptId);
  }

  Future<void> _touch(String receiptId) => (db.update(db.receipts)..where((r) => r.id.equals(receiptId)))
      .write(ReceiptsCompanion(updatedAt: Value(DateTime.now())));

  Future<void> updateItem(int id, ReceiptItemsCompanion changes) async {
    await (db.update(db.receiptItems)..where((i) => i.id.equals(id))).write(changes);
    await _touchItem(id);
  }

  Future<void> deleteItem(int id) async {
    await _touchItem(id);
    await (db.delete(db.receiptItems)..where((i) => i.id.equals(id))).go();
  }

  Future<void> addItem(String receiptId, String name, double amount) async {
    await db
        .into(db.receiptItems)
        .insert(
          ReceiptItemsCompanion.insert(
            receiptId: receiptId,
            name: name,
            amount: amount,
            sortOrder: const Value(999),
          ),
        );
    await _touch(receiptId);
  }

  /// Every receipt read from one shared file: "id", "id#2", "id#3"…
  Future<void> setStatusForSubmission(String submissionId, String status) =>
      (db.update(db.receipts)
            ..where((r) => r.submissionId.equals(submissionId) | r.submissionId.like('$submissionId#%')))
          .write(
            ReceiptsCompanion(
              status: Value(status),
              decidedAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );

  Future<void> setStatus(String id, String status) =>
      updateReceipt(id, ReceiptsCompanion(status: Value(status), decidedAt: Value(DateTime.now())));

  Future<void> deleteReceipt(String id) async {
    final r = await (db.select(db.receipts)..where((t) => t.id.equals(id))).getSingleOrNull();
    await (db.delete(db.receipts)..where((t) => t.id.equals(id))).go();
    if (r != null) onDeleted?.call(id);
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
