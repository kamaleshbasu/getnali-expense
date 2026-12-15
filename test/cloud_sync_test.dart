// v1.3.0 Cloud sync: two phones, one account, a fake server.
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:expenses/data/db.dart';
import 'package:expenses/data/receipt_repository.dart';
import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/services/archive_service.dart';
import 'package:expenses/services/cloud_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory cloud_receipts + R2 with the same rules as the server: server
/// time orders rows, and an older client edit never replaces a newer one.
class FakeCloud {
  final rows = <String, CloudRow>{};
  final images = <String, Uint8List>{};
  int quota = 1 << 30;
  DateTime _clock = DateTime.utc(2026, 12, 14);
  DateTime _tick() => _clock = _clock.add(const Duration(seconds: 1));
}

class FakeRemote implements CloudRemote {
  FakeRemote(this.cloud, this.db);
  final FakeCloud cloud;
  final AppDatabase db;

  @override
  Future<List<CloudRow>> pull(DateTime? since) async {
    final out = cloud.rows.values.where((r) => since == null || r.serverUpdatedAt!.isAfter(since)).toList()
      ..sort((a, b) => a.serverUpdatedAt!.compareTo(b.serverUpdatedAt!));
    return out;
  }

  @override
  Future<void> push(List<CloudRow> rows) async {
    for (final r in rows) {
      final old = cloud.rows[r.id];
      if (old != null && r.clientUpdatedAt.isBefore(old.clientUpdatedAt)) continue;
      cloud.rows[r.id] = CloudRow(
        id: r.id,
        data: jsonDecode(jsonEncode(r.data)) as Map<String, dynamic>,
        hasImage: r.hasImage,
        deleted: r.deleted,
        clientUpdatedAt: r.clientUpdatedAt,
        serverUpdatedAt: cloud._tick(),
      );
    }
  }

  @override
  Future<Set<String>> uploadImages(List<Receipt> receipts) async {
    final used = cloud.images.values.fold<int>(0, (s, b) => s + b.length);
    if (used + receipts.length * 10 > cloud.quota) throw CloudFullException(used, cloud.quota);
    for (final r in receipts) {
      cloud.images[r.id] = Uint8List(10);
      await (db.update(db.receipts)..where((t) => t.id.equals(r.id)))
          .write(ReceiptsCompanion(archiveKey: Value('u/${r.id}.jpg')));
    }
    return receipts.map((r) => r.id).toSet();
  }

  @override
  Future<Map<String, String>> downloadImages(List<String> ids) async =>
      {for (final id in ids) if (cloud.images.containsKey(id)) id: '/phone2/$id.jpg'};
}

class Phone {
  Phone._(this.db, this.repo, this.sync);
  final AppDatabase db;
  final ReceiptRepository repo;
  final CloudSyncService sync;

  static Future<Phone> make(FakeCloud cloud, SharedPreferences prefs, String name) async {
    final db = AppDatabase(NativeDatabase.memory());
    final account = 'u1-$name'; // separate prefs keys per phone in one test
    final repo = ReceiptRepository(db, onDeleted: (id) => CloudSyncService.recordDelete(prefs, account, id));
    return Phone._(
      db,
      repo,
      CloudSyncService(db: db, repo: repo, prefs: prefs, account: account, remote: FakeRemote(cloud, db)),
    );
  }

  Future<String> add(String merchant, double total, {String? image}) async => repo.saveExtracted(
    x: ExtractedReceipt.parse(jsonEncode({
      'receipts': [
        {
          'kind': 'receipt', 'merchant': merchant, 'date': '2026-12-10', 'currency': 'SGD',
          'items': [{'name': 'Thing', 'quantity': 1, 'unit_price': total, 'amount': total, 'category': 'Dining'}],
          'subtotal': total, 'taxes': [], 'tip': 0, 'discount': 0, 'discount_timing': 'after_tax',
          'invoice_number': '', 'total': total, 'payment_method': '', 'category': 'Dining',
          'confidence': 0.9, 'notes': '',
        },
      ],
    })),
    baseCurrency: 'SGD',
    origin: const ReceiptOrigin(source: 'camera'),
    categories: await db.select(db.categories).get(),
    filePath: image,
  );
}

void main() {
  late FakeCloud cloud;
  late SharedPreferences prefs;
  late Phone a;
  late Phone b;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    cloud = FakeCloud();
    a = await Phone.make(cloud, prefs, 'a');
    b = await Phone.make(cloud, prefs, 'b');
  });

  tearDown(() async {
    await a.db.close();
    await b.db.close();
  });

  test('a receipt added on one phone appears on the other with items', () async {
    final id = await a.add('Kopi', 4.5);
    expect((await a.sync.sync()).pushed, 1);
    final res = await b.sync.sync();
    expect(res.pulled, 1);
    final r = (await b.repo.byId(id))!;
    expect(r.merchant, 'Kopi');
    expect(await b.db.select(b.db.receiptItems).get(), hasLength(1));
  });

  test('images upload once and download on the other phone', () async {
    final id = await a.add('Kopi', 4.5, image: '/phone1/k.jpg');
    await a.sync.sync();
    expect(cloud.images.keys, [id]);
    expect(cloud.rows[id]!.hasImage, isTrue);
    await b.sync.sync();
    expect((await b.repo.byId(id))!.imagePath, '/phone2/$id.jpg');
    // Syncing again doesn't upload the image again.
    await a.sync.sync();
    expect(cloud.images, hasLength(1));
  });

  test('edits sync and the newer edit wins', () async {
    final id = await a.add('Kopi', 4.5);
    await a.sync.sync();
    await b.sync.sync();
    await Future<void>.delayed(const Duration(milliseconds: 1100)); // times are stored to the second
    await b.repo.updateReceipt(id, const ReceiptsCompanion(merchant: Value('Kopi Tiam')));
    await b.sync.sync();
    await a.sync.sync();
    expect((await a.repo.byId(id))!.merchant, 'Kopi Tiam');
  });

  test('item edits count as receipt edits', () async {
    final id = await a.add('Kopi', 4.5);
    await a.sync.sync();
    await b.sync.sync();
    await Future<void>.delayed(const Duration(milliseconds: 1100)); // times are stored to the second
    await a.repo.addItem(id, 'Toast', 2);
    await a.sync.sync();
    await b.sync.sync();
    expect(await b.db.select(b.db.receiptItems).get(), hasLength(2));
  });

  test('deletes travel to other phones', () async {
    final id = await a.add('Kopi', 4.5);
    await a.sync.sync();
    await b.sync.sync();
    await Future<void>.delayed(const Duration(milliseconds: 1100)); // times are stored to the second
    await a.repo.deleteReceipt(id);
    await a.sync.sync();
    expect(cloud.rows[id]!.deleted, isTrue);
    expect((await b.sync.sync()).deleted, 1);
    expect(await b.repo.byId(id), isNull);
  });

  test('a full cloud still syncs records, without the images', () async {
    cloud.quota = 5;
    final id = await a.add('Kopi', 4.5, image: '/phone1/k.jpg');
    final res = await a.sync.sync();
    expect(res.storageFull, isTrue);
    expect(cloud.rows[id], isNotNull);
    expect(cloud.rows[id]!.hasImage, isFalse);
  });

  test('pulled receipts are not changed by being pushed back', () async {
    final id = await a.add('Kopi', 4.5);
    await a.sync.sync();
    final before = cloud.rows[id]!.clientUpdatedAt;
    await b.sync.sync();
    await b.sync.sync();
    expect(cloud.rows[id]!.clientUpdatedAt, before);
    expect((await b.sync.sync()).pulled, 0);
  });
}
