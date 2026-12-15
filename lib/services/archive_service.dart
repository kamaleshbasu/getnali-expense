import 'dart:io';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/db.dart';
import '../data/receipt_repository.dart';

class ArchiveException implements Exception {
  ArchiveException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Cloud storage is full (413 from the archive function).
class CloudFullException extends ArchiveException {
  CloudFullException(this.usedBytes, this.quotaBytes) : super('Your cloud storage is full.');
  final int usedBytes;
  final int quotaBytes;
}

/// Plan state and storage use, from the archive function's `status`.
class CloudUsage {
  const CloudUsage({required this.entitled, required this.usedBytes, required this.quotaBytes, this.tier});
  final bool entitled;
  final int usedBytes;
  final int quotaBytes;
  final String? tier;
  double get fraction => quotaBytes <= 0 ? 0 : (usedBytes / quotaBytes).clamp(0, 1).toDouble();
  bool get nearlyFull => fraction >= 0.8;
}

class ArchiveProgress {
  const ArchiveProgress(this.done, this.total);
  final int done;
  final int total;
}

/// Paid cloud archive: moves receipt images to Cloudflare R2 (via the
/// `archive` edge function's presigned URLs) and brings them back on demand.
class ArchiveService {
  ArchiveService(this._sb, this._repo, {http.Client? client}) : _http = client ?? http.Client();
  final SupabaseClient _sb;
  final ReceiptRepository _repo;
  final http.Client _http;

  static const _batch = 50;

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final res = await _sb.functions.invoke('archive', body: body);
      return (res.data as Map).cast<String, dynamic>();
    } on FunctionException catch (e) {
      final d = e.details;
      if (e.status == 413 && d is Map) {
        throw CloudFullException((d['usedBytes'] as num?)?.toInt() ?? 0, (d['quotaBytes'] as num?)?.toInt() ?? 0);
      }
      throw ArchiveException(
          (d is Map ? d['error'] as String? : null) ?? 'The archive service is unavailable.');
    }
  }

  Future<bool> isEntitled() async => (await usage()).entitled;

  Future<CloudUsage> usage() async {
    final r = await _call({'action': 'status'});
    return CloudUsage(
      entitled: r['entitled'] == true,
      usedBytes: (r['usedBytes'] as num?)?.toInt() ?? 0,
      quotaBytes: (r['quotaBytes'] as num?)?.toInt() ?? 0,
      tier: r['tier'] as String?,
    );
  }

  /// Cloud sync: copies images to R2 and keeps them on the phone. Records the
  /// key without marking the receipt edited. Returns the ids stored.
  Future<Set<String>> upload(List<Receipt> receipts) async {
    final todo = receipts.where((r) => r.imagePath != null && File(r.imagePath!).existsSync()).toList();
    final done = <String>{};
    final month = DateFormat('yyyy-MM');
    for (var i = 0; i < todo.length; i += _batch) {
      final chunk = todo.sublist(i, (i + _batch).clamp(0, todo.length));
      final res = await _call({
        'action': 'upload',
        'items': [
          for (final r in chunk)
            {
              'receiptId': r.id,
              'month': month.format(r.purchaseDate),
              'mime': r.mimeType ?? 'image/jpeg',
              'size': File(r.imagePath!).lengthSync(),
            },
        ],
      });
      final byId = {for (final r in chunk) r.id: r};
      final uploaded = <Map<String, dynamic>>[];
      for (final it in (res['items'] as List).cast<Map>()) {
        final r = byId[it['receiptId']]!;
        final put = await _http.put(
          Uri.parse(it['url'] as String),
          headers: {'content-type': r.mimeType ?? 'image/jpeg'},
          body: await File(r.imagePath!).readAsBytes(),
        );
        if (put.statusCode >= 200 && put.statusCode < 300) {
          uploaded.add({'receiptId': r.id, 'key': it['key'], 'mime': r.mimeType ?? 'image/jpeg'});
        }
      }
      if (uploaded.isEmpty) continue;
      final confirmed = ((await _call({'action': 'confirm', 'items': uploaded}))['confirmed'] as List)
          .cast<String>()
          .toSet();
      for (final u in uploaded) {
        final id = u['receiptId'] as String;
        if (!confirmed.contains(id)) continue;
        await (_repo.db.update(_repo.db.receipts)..where((t) => t.id.equals(id)))
            .write(ReceiptsCompanion(archiveKey: Value(u['key'] as String)));
        done.add(id);
      }
    }
    return done;
  }

  /// Downloads stored images for [ids]; returns id -> new local path.
  Future<Map<String, String>> download(List<String> ids) async {
    final out = <String, String>{};
    for (var i = 0; i < ids.length; i += _batch) {
      final chunk = ids.sublist(i, (i + _batch).clamp(0, ids.length));
      final res = await _call({'action': 'download', 'receiptIds': chunk});
      for (final it in (res['items'] as List).cast<Map>()) {
        final get = await _http.get(Uri.parse(it['url'] as String));
        if (get.statusCode != 200) continue;
        out[it['receiptId'] as String] = await _repo.storeFile(get.bodyBytes, _ext(it['mime'] as String? ?? 'image/jpeg'));
      }
    }
    return out;
  }

  /// Deletes the whole cloud copy: images and synced records.
  Future<void> deleteAll() => _call({'action': 'delete_all'});

  /// Uploads each receipt's image, then removes it from the phone once the
  /// server confirms it is stored. Returns how many were archived.
  Future<int> archive(List<Receipt> receipts, {void Function(ArchiveProgress)? onProgress}) async {
    final todo = receipts.where((r) => r.imagePath != null && File(r.imagePath!).existsSync()).toList();
    var done = 0;
    final month = DateFormat('yyyy-MM');
    for (var i = 0; i < todo.length; i += _batch) {
      final chunk = todo.sublist(i, (i + _batch).clamp(0, todo.length));
      final res = await _call({
        'action': 'upload',
        'items': [
          for (final r in chunk)
            {
              'receiptId': r.id,
              'month': month.format(r.purchaseDate),
              'mime': r.mimeType ?? 'image/jpeg',
              'size': File(r.imagePath!).lengthSync(),
            },
        ],
      });
      final byId = {for (final r in chunk) r.id: r};
      final uploaded = <Map<String, dynamic>>[];
      for (final it in (res['items'] as List).cast<Map>()) {
        final r = byId[it['receiptId']]!;
        final put = await _http.put(
          Uri.parse(it['url'] as String),
          headers: {'content-type': r.mimeType ?? 'image/jpeg'},
          body: await File(r.imagePath!).readAsBytes(),
        );
        if (put.statusCode >= 200 && put.statusCode < 300) {
          uploaded.add({
            'receiptId': r.id,
            'key': it['key'],
            'mime': r.mimeType ?? 'image/jpeg',
          });
        }
      }
      if (uploaded.isEmpty) continue;
      final confirmed = ((await _call({'action': 'confirm', 'items': uploaded}))['confirmed'] as List)
          .cast<String>()
          .toSet();
      for (final u in uploaded) {
        final id = u['receiptId'] as String;
        if (!confirmed.contains(id)) continue;
        await _repo.markArchived(id, u['key'] as String);
        done++;
        onProgress?.call(ArchiveProgress(done, todo.length));
      }
    }
    return done;
  }

  /// Downloads archived images back onto the phone. Returns how many came back.
  Future<int> restore(List<Receipt> receipts, {void Function(ArchiveProgress)? onProgress}) async {
    final todo = receipts.where((r) => r.archivedAt != null && r.imagePath == null).toList();
    var done = 0;
    for (var i = 0; i < todo.length; i += _batch) {
      final chunk = todo.sublist(i, (i + _batch).clamp(0, todo.length));
      final res = await _call({'action': 'download', 'receiptIds': chunk.map((r) => r.id).toList()});
      for (final it in (res['items'] as List).cast<Map>()) {
        final get = await _http.get(Uri.parse(it['url'] as String));
        if (get.statusCode != 200) continue;
        final mime = it['mime'] as String? ?? 'image/jpeg';
        final path = await _repo.storeFile(get.bodyBytes, _ext(mime));
        await _repo.markRestored(it['receiptId'] as String, path);
        done++;
        onProgress?.call(ArchiveProgress(done, todo.length));
      }
    }
    return done;
  }

  Future<void> deleteFromArchive(List<String> receiptIds) async {
    if (receiptIds.isEmpty) return;
    await _call({'action': 'delete', 'receiptIds': receiptIds});
  }

  static String _ext(String mime) => switch (mime) {
        'application/pdf' => 'pdf',
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/gif' => 'gif',
        _ => 'jpg',
      };
}

/// Local bookkeeping for archived images.
extension ArchiveRepo on ReceiptRepository {
  Future<List<Receipt>> withImagesBetween(DateTime from, DateTime to) => (db.select(db.receipts)
        ..where((r) =>
            r.purchaseDate.isBiggerOrEqualValue(from) &
            r.purchaseDate.isSmallerThanValue(to) &
            r.imagePath.isNotNull()))
      .get();

  Future<List<Receipt>> archivedOffPhoneBetween(DateTime from, DateTime to) =>
      (db.select(db.receipts)
            ..where((r) =>
                r.purchaseDate.isBiggerOrEqualValue(from) &
                r.purchaseDate.isSmallerThanValue(to) &
                r.archivedAt.isNotNull() &
                r.imagePath.isNull()))
          .get();

  Future<void> markArchived(String id, String key) async {
    final r = await (db.select(db.receipts)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (r == null) return;
    await updateReceipt(
      id,
      ReceiptsCompanion(
        archivedAt: Value(DateTime.now()),
        archiveKey: Value(key),
        imagePath: const Value(null),
      ),
    );
    final path = r.imagePath;
    if (path != null) {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    }
  }

  Future<void> markRestored(String id, String path) =>
      updateReceipt(id, ReceiptsCompanion(imagePath: Value(path)));
}
