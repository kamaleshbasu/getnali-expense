import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../core/icons.dart';

part 'db.g.dart';

/// A scanned or imported receipt. Amounts are in [currency].
class Receipts extends Table {
  TextColumn get id => text()();
  TextColumn get merchant => text().withDefault(const Constant(''))();
  DateTimeColumn get purchaseDate => dateTime()();
  TextColumn get currency => text().withLength(min: 3, max: 3)();
  RealColumn get subtotal => real().withDefault(const Constant(0))();
  RealColumn get taxTotal => real().withDefault(const Constant(0))();
  RealColumn get tip => real().withDefault(const Constant(0))();
  RealColumn get discount => real().withDefault(const Constant(0))();

  /// True when [discount] came off the items before tax and service charge
  /// were worked out (taxes are on the discounted amount).
  BoolColumn get discountBeforeTax => boolean().withDefault(const Constant(false))();

  /// Receipt, invoice, order or transaction number as printed.
  TextColumn get invoiceNumber => text().nullable()();
  RealColumn get total => real().withDefault(const Constant(0))();
  TextColumn get categoryId => text().nullable()();
  TextColumn get paymentMethod => text().nullable()();
  TextColumn get imagePath => text().nullable()();
  TextColumn get mimeType => text().nullable()();

  /// camera | library | pdf | file | invitee
  TextColumn get source => text().withDefault(const Constant('camera'))();

  /// Null means the account owner added it.
  TextColumn get uploadedByUserId => text().nullable()();
  TextColumn get uploadedByEmail => text().nullable()();

  /// accepted | rejected
  TextColumn get status => text().withDefault(const Constant('accepted'))();
  TextColumn get submissionId => text().nullable().unique()();
  TextColumn get llmProvider => text().nullable()();
  TextColumn get llmModel => text().nullable()();
  TextColumn get rawJson => text().nullable()();
  BoolColumn get needsReview => boolean().withDefault(const Constant(false))();
  TextColumn get duplicateOfId => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// Set when the image was uploaded to the cloud archive.
  DateTimeColumn get archivedAt => dateTime().nullable()();
  TextColumn get archiveKey => text().nullable()();

  /// Exchange rate frozen when the receipt was entered: units of [fxBase]
  /// per 1 unit of [currency]. Totals don't move when rates change later.
  RealColumn get fxRate => real().nullable()();
  TextColumn get fxBase => text().nullable()();

  /// When the owner accepted or rejected it (shared receipts).
  DateTimeColumn get decidedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class ReceiptItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get receiptId =>
      text().references(Receipts, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  RealColumn get quantity => real().withDefault(const Constant(1))();
  RealColumn get unitPrice => real().nullable()();
  RealColumn get amount => real()();
  TextColumn get categoryId => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class TaxLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get receiptId =>
      text().references(Receipts, #id, onDelete: KeyAction.cascade)();
  TextColumn get label => text()();
  RealColumn get ratePercent => real().nullable()();
  RealColumn get amount => real()();
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get iconCodePoint => integer()();
  IntColumn get colorValue => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Units of [currency] per 1 USD.
class FxRates extends Table {
  TextColumn get currency => text()();
  RealColumn get perUsd => real()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {currency};
}

@DriftDatabase(tables: [Receipts, ReceiptItems, TaxLines, Categories, FxRates])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'expenses'));

  /// One database file per account on this phone (see dbNameFor).
  AppDatabase.named(String name) : super(driftDatabase(name: name));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await batch((b) => b.insertAll(categories, defaultCategories));
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(receipts, receipts.archivedAt);
            await m.addColumn(receipts, receipts.archiveKey);
          }
          if (from < 3) {
            await m.addColumn(receipts, receipts.fxRate);
            await m.addColumn(receipts, receipts.fxBase);
            await m.addColumn(receipts, receipts.decidedAt);
          }
          if (from < 4) {
            await m.addColumn(receipts, receipts.discountBeforeTax);
            await m.addColumn(receipts, receipts.invoiceNumber);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

final defaultCategories = <CategoriesCompanion>[
  _cat('groceries', 'Groceries', categoryIcons[0].codePoint, 0xFF50AC95, 0),
  _cat('dining', 'Dining', categoryIcons[1].codePoint, 0xFFEF7D5C, 1),
  _cat('transport', 'Transport', categoryIcons[2].codePoint, 0xFF2F7A68, 2),
  _cat('fuel', 'Fuel', categoryIcons[3].codePoint, 0xFF9A7A1E, 3),
  _cat('shopping', 'Shopping', categoryIcons[4].codePoint, 0xFF7FD3B3, 4),
  _cat('utilities', 'Utilities', categoryIcons[5].codePoint, 0xFF12332B, 5),
  _cat('health', 'Health', categoryIcons[6].codePoint, 0xFFC94F3D, 6),
  _cat('entertainment', 'Entertainment', categoryIcons[7].codePoint, 0xFFF3C75B, 7),
  _cat('travel', 'Travel', categoryIcons[8].codePoint, 0xFF6B7C76, 8),
  _cat('other', 'Other', categoryIcons[9].codePoint, 0xFFB7C6BF, 9),
];

CategoriesCompanion _cat(String id, String name, int icon, int color, int order) =>
    CategoriesCompanion.insert(
      id: id,
      name: name,
      iconCodePoint: icon,
      colorValue: color,
      isDefault: const Value(true),
      sortOrder: Value(order),
    );
