import 'dart:io';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/db.dart';
import '../data/receipt_repository.dart';
import 'archive_service.dart';

/// One receipt as stored in `cloud_receipts`.
class CloudRow {
  CloudRow({
    required this.id,
    required this.data,
    required this.hasImage,
    required this.deleted,
    required this.clientUpdatedAt,
    this.serverUpdatedAt,
  });
  final String id;

  /// {receipt: {...}, items: [...], taxes: [...]}; empty when deleted.
  final Map<String, dynamic> data;
  final bool hasImage;
  final bool deleted;
  final DateTime clientUpdatedAt;
  final DateTime? serverUpdatedAt;

  Map<String, dynamic> toRow(String userId) => {
    'user_id': userId,
    'id': id,
    'data': data,
    'has_image': hasImage,
    'deleted': deleted,
    'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
  };

  factory CloudRow.fromRow(Map<String, dynamic> r) => CloudRow(
    id: r['id'] as String,
    data: (r['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    hasImage: r['has_image'] == true,
    deleted: r['deleted'] == true,
    clientUpdatedAt: DateTime.parse(r['client_updated_at'] as String),
    serverUpdatedAt: DateTime.parse(r['updated_at'] as String),
  );
}

/// The server side of sync. [SupabaseCloudRemote] in the app, a fake in tests.
abstract class CloudRemote {
  /// Rows changed after [since] (server time), oldest first.
  Future<List<CloudRow>> pull(DateTime? since);
  Future<void> push(List<CloudRow> rows);

  /// Uploads the images and returns the ids stored.
  Future<Set<String>> uploadImages(List<Receipt> receipts);

  /// Downloads images onto the phone; returns id -> local path.
  Future<Map<String, String>> downloadImages(List<String> receiptIds);
}

class SupabaseCloudRemote implements CloudRemote {
  SupabaseCloudRemote(this._sb, this._archive);
  final SupabaseClient _sb;
  final ArchiveService _archive;
  static const _page = 500;

  @override
  Future<List<CloudRow>> pull(DateTime? since) async {
    final out = <CloudRow>[];
    var from = since;
    while (true) {
      var q = _sb.from('cloud_receipts').select();
      if (from != null) q = q.gt('updated_at', from.toUtc().toIso8601String());
      final rows = await q.order('updated_at').limit(_page);
      out.addAll(rows.map(CloudRow.fromRow));
      if (rows.length < _page) return out;
      from = out.last.serverUpdatedAt;
    }
  }

  @override
  Future<void> push(List<CloudRow> rows) async {
    final uid = _sb.auth.currentUser!.id;
    for (var i = 0; i < rows.length; i += 200) {
      final chunk = rows.sublist(i, (i + 200).clamp(0, rows.length));
      await _sb.from('cloud_receipts').upsert([for (final r in chunk) r.toRow(uid)]);
    }
  }

  @override
  Future<Set<String>> uploadImages(List<Receipt> receipts) => _archive.upload(receipts);

  @override
  Future<Map<String, String>> downloadImages(List<String> ids) => _archive.download(ids);
}

class CloudSyncResult {
  bool storageFull = false;
  int pushed = 0;
  int pulled = 0;
  int deleted = 0;
}

/// Keeps this phone's receipts and the account's cloud copy in step.
/// Last edit wins per receipt; deletions travel as markers.
class CloudSyncService {
  CloudSyncService({
    required this.db,
    required this.repo,
    required this.prefs,
    required this.account,
    required this.remote,
  });
  final AppDatabase db;
  final ReceiptRepository repo;
  final SharedPreferences prefs;
  final String account;
  final CloudRemote remote;

  String get _pullKey => 'cloud.$account.lastPull';
  String get _pushKey => 'cloud.$account.lastPush';
  static String deletedKey(String account) => 'cloud.$account.deleted';

  /// Remembers a local delete until it has been pushed.
  static Future<void> recordDelete(SharedPreferences prefs, String account, String id) async {
    final k = deletedKey(account);
    final ids = {...?prefs.getStringList(k), id};
    await prefs.setStringList(k, ids.toList());
  }

  DateTime? _time(String k) {
    final ms = prefs.getInt(k);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  bool _running = false;

  Future<CloudSyncResult> sync() async {
    final res = CloudSyncResult();
    if (_running) return res;
    _running = true;
    try {
      await _push(res);
      await _pull(res);
    } finally {
      _running = false;
    }
    return res;
  }

  Future<void> _push(CloudSyncResult res) async {
    final since = _time(_pushKey);
    final q = db.select(db.receipts);
    // Times are stored to the second, so include the boundary second; re-sending
    // an unchanged receipt is harmless.
    if (since != null) q.where((r) => r.updatedAt.isBiggerOrEqualValue(since.toLocal()));
    final changed = await q.get();

    // Images first, so a record never points at an image that isn't there.
    final needImage = changed.where((r) => r.imagePath != null && r.archiveKey == null).toList();
    var uploaded = <String>{};
    try {
      if (needImage.isNotEmpty) uploaded = await remote.uploadImages(needImage);
    } on CloudFullException {
      // Storage full: records still sync; images wait for space or an upgrade.
      res.storageFull = true;
    }

    final rows = <CloudRow>[];
    var mark = since;
    for (final r in changed) {
      final fresh = uploaded.contains(r.id) ? (await repo.byId(r.id)) ?? r : r;
      rows.add(await _toRow(fresh));
      if (mark == null || r.updatedAt.toUtc().isAfter(mark)) mark = r.updatedAt.toUtc();
    }
    final deleted = prefs.getStringList(deletedKey(account)) ?? const [];
    final now = DateTime.now();
    for (final id in deleted) {
      rows.add(CloudRow(id: id, data: const {}, hasImage: false, deleted: true, clientUpdatedAt: now));
    }
    if (rows.isEmpty) return;
    await remote.push(rows);
    res.pushed = rows.length;
    if (mark != null) await prefs.setInt(_pushKey, mark.millisecondsSinceEpoch);
    // Only clear what was sent; a delete made meanwhile stays queued.
    final left = (prefs.getStringList(deletedKey(account)) ?? const []).where((d) => !deleted.contains(d));
    await prefs.setStringList(deletedKey(account), left.toList());
  }

  Future<CloudRow> _toRow(Receipt r) async {
    final items = await (db.select(db.receiptItems)..where((i) => i.receiptId.equals(r.id))).get();
    final taxes = await (db.select(db.taxLines)..where((t) => t.receiptId.equals(r.id))).get();
    return CloudRow(
      id: r.id,
      data: {
        // The phone path means nothing on another phone.
        'receipt': r.toJson()..['imagePath'] = null,
        'items': [for (final i in items) i.toJson()..remove('id')],
        'taxes': [for (final t in taxes) t.toJson()..remove('id')],
      },
      hasImage: r.archiveKey != null,
      deleted: false,
      clientUpdatedAt: r.updatedAt,
    );
  }

  Future<void> _pull(CloudSyncResult res) async {
    final rows = await remote.pull(_time(_pullKey));
    if (rows.isEmpty) return;
    final wantImage = <String>[];
    DateTime? newestApplied;
    await db.transaction(() async {
      for (final row in rows) {
        final local = await repo.byId(row.id);
        // Not newer than what's here (including our own push coming back).
        if (local != null && !row.clientUpdatedAt.isAfter(local.updatedAt)) continue;
        if (row.deleted) {
          if (local != null) {
            await (db.delete(db.receipts)..where((t) => t.id.equals(row.id))).go();
            final path = local.imagePath;
            if (path != null && File(path).existsSync()) await File(path).delete();
            res.deleted++;
          }
          continue;
        }
        final data = row.data;
        final r = Receipt.fromJson({
          ...(data['receipt'] as Map).cast<String, dynamic>(),
          'imagePath': local?.imagePath,
        });
        await db.into(db.receipts).insertOnConflictUpdate(r);
        await (db.delete(db.receiptItems)..where((i) => i.receiptId.equals(r.id))).go();
        await (db.delete(db.taxLines)..where((t) => t.receiptId.equals(r.id))).go();
        for (final i in (data['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
          final x = ReceiptItem.fromJson({...i, 'id': 0});
          await db.into(db.receiptItems).insert(x.toCompanion(true).copyWith(id: const Value.absent()));
        }
        for (final t in (data['taxes'] as List? ?? const []).cast<Map<String, dynamic>>()) {
          final x = TaxLine.fromJson({...t, 'id': 0});
          await db.into(db.taxLines).insert(x.toCompanion(true).copyWith(id: const Value.absent()));
        }
        if (row.hasImage && local?.imagePath == null) wantImage.add(r.id);
        res.pulled++;
        final applied = r.updatedAt.toUtc();
        if (newestApplied == null || applied.isAfter(newestApplied!)) newestApplied = applied;
      }
    });
    final last = rows.last.serverUpdatedAt;
    if (last != null) await prefs.setInt(_pullKey, last.millisecondsSinceEpoch);
    // What came from the cloud doesn't need pushing back.
    final pushed = _time(_pushKey);
    if (newestApplied != null && (pushed == null || newestApplied!.isAfter(pushed))) {
      await prefs.setInt(_pushKey, newestApplied!.millisecondsSinceEpoch);
    }
    if (wantImage.isNotEmpty) {
      final paths = await remote.downloadImages(wantImage);
      for (final e in paths.entries) {
        // Straight write: setting the image path isn't an edit to sync.
        await (db.update(db.receipts)..where((t) => t.id.equals(e.key)))
            .write(ReceiptsCompanion(imagePath: Value(e.value)));
      }
    }
  }

  /// Forget sync progress, e.g. after switching back to "On this phone".
  Future<void> reset() async {
    await prefs.remove(_pullKey);
    await prefs.remove(_pushKey);
    await prefs.remove(deletedKey(account));
  }
}
