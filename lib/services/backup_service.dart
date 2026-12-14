import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db.dart';

/// Result of a restore.
class RestoreResult {
  RestoreResult(this.added, this.skipped);
  final int added;

  /// Already on this phone (same receipt id), left as they are.
  final int skipped;
}

/// Free "on this phone" storage: one `.nali-backup` file (a zip of
/// `backup.json` plus the receipt images) that the user saves wherever they
/// like and restores after a reinstall or on a new phone.
class BackupService {
  BackupService(this.db, this.prefs);
  final AppDatabase db;
  final SharedPreferences prefs;

  static const format = 'nali-expenses-backup';
  static const version = 1;
  static const _lastKey = 'backup.lastAt';

  DateTime? get lastBackupAt {
    final ms = prefs.getInt(_lastKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// No backup in the last 30 days and there is something to lose.
  Future<bool> isDue({DateTime? now}) async {
    final last = lastBackupAt;
    now ??= DateTime.now();
    if (last != null && now.difference(last) < const Duration(days: 30)) return false;
    final any = await (db.select(db.receipts)..limit(1)).get();
    return any.isNotEmpty;
  }

  Future<void> markBackedUp([DateTime? at]) =>
      prefs.setInt(_lastKey, (at ?? DateTime.now()).millisecondsSinceEpoch);

  /// Everything except the images, as JSON.
  Future<Map<String, dynamic>> snapshot() async {
    final receipts = await db.select(db.receipts).get();
    final items = await db.select(db.receiptItems).get();
    final taxes = await db.select(db.taxLines).get();
    final cats = await db.select(db.categories).get();
    return {
      'format': format,
      'version': version,
      'schema': db.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'receipts': [
        for (final r in receipts)
          {
            ...r.toJson(),
            // Images travel inside the zip; the phone path is meaningless elsewhere.
            'imagePath': null,
            'image': r.imagePath == null ? null : _imageName(r),
          },
      ],
      'items': [for (final i in items) i.toJson()..remove('id')],
      'taxes': [for (final t in taxes) t.toJson()..remove('id')],
      'categories': [for (final c in cats) c.toJson()],
    };
  }

  static String _imageName(Receipt r) {
    final ext = p.extension(r.imagePath!).replaceFirst('.', '');
    return 'images/${r.id}.${ext.isEmpty ? 'jpg' : ext}';
  }

  /// Writes the backup zip to a temporary file and returns it.
  Future<File> create() async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final path = p.join(dir.path, 'receipts-$stamp.nali-backup');
    final snap = await snapshot();
    final enc = ZipFileEncoder()..create(path);
    final json = utf8.encode(jsonEncode(snap));
    enc.addArchiveFile(ArchiveFile('backup.json', json.length, json));
    for (final r in await db.select(db.receipts).get()) {
      final img = r.imagePath;
      if (img == null || !File(img).existsSync()) continue;
      await enc.addFile(File(img), _imageName(r));
    }
    enc.close();
    return File(path);
  }

  /// Adds the receipts in [file] that aren't on this phone yet.
  Future<RestoreResult> restore(File file) async {
    final input = InputFileStream(file.path);
    try {
      final zip = ZipDecoder().decodeBuffer(input);
      final jsonFile = zip.findFile('backup.json');
      if (jsonFile == null) throw const FormatException("This isn't a receipts backup file.");
      final snap = jsonDecode(utf8.decode(jsonFile.content as List<int>)) as Map<String, dynamic>;
      return await restoreSnapshot(snap, readImage: (name) {
        final f = zip.findFile(name);
        return f == null ? null : Uint8List.fromList(f.content as List<int>);
      });
    } finally {
      await input.close();
    }
  }

  /// Merges a backup into this phone's database. Receipts are matched by id,
  /// so restoring the same file twice adds nothing the second time.
  Future<RestoreResult> restoreSnapshot(
    Map<String, dynamic> snap, {
    required Uint8List? Function(String name) readImage,
    Future<String> Function(Uint8List bytes, String ext)? storeImage,
  }) async {
    if (snap['format'] != format) throw const FormatException("This isn't a receipts backup file.");
    if ((snap['version'] as num? ?? 0) > version) {
      throw const FormatException('This backup was made by a newer version of the app. Update the app first.');
    }
    final store = storeImage ?? _storeImage;
    final have = {for (final r in await db.select(db.receipts).get()) r.id};
    final added = <String>{};
    var skipped = 0;

    // Write the images first, outside the transaction (file IO).
    final images = <String, String>{};
    for (final r in (snap['receipts'] as List).cast<Map<String, dynamic>>()) {
      final id = r['id'] as String;
      final name = r['image'] as String?;
      if (have.contains(id) || name == null) continue;
      final bytes = readImage(name);
      if (bytes != null) images[id] = await store(bytes, p.extension(name).replaceFirst('.', ''));
    }

    await db.transaction(() async {
      for (final c in (snap['categories'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        await db.into(db.categories).insert(Category.fromJson(c), mode: InsertMode.insertOrIgnore);
      }
      for (final r in (snap['receipts'] as List).cast<Map<String, dynamic>>()) {
        final id = r['id'] as String;
        if (have.contains(id)) {
          skipped++;
          continue;
        }
        final row = Receipt.fromJson({...r, 'imagePath': images[id]}..remove('image'));
        await db.into(db.receipts).insert(row);
        added.add(id);
      }
      for (final i in (snap['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        if (!added.contains(i['receiptId'])) continue;
        final x = ReceiptItem.fromJson({...i, 'id': 0});
        await db.into(db.receiptItems).insert(x.toCompanion(true).copyWith(id: const Value.absent()));
      }
      for (final t in (snap['taxes'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        if (!added.contains(t['receiptId'])) continue;
        final x = TaxLine.fromJson({...t, 'id': 0});
        await db.into(db.taxLines).insert(x.toCompanion(true).copyWith(id: const Value.absent()));
      }
    });
    return RestoreResult(added.length, skipped);
  }

  static Future<String> _storeImage(Uint8List bytes, String ext) async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'receipts'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final name = '${DateTime.now().microsecondsSinceEpoch}-${bytes.length}.${ext.isEmpty ? 'jpg' : ext}';
    final f = File(p.join(dir.path, name));
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }
}
