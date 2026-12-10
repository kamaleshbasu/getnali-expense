import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/receipt_repository.dart';
import '../collab_service.dart';
import '../fx_service.dart';
import 'xlsx_export.dart';

class ExportFile {
  ExportFile(this.bytes, this.filename, this.receiptCount);
  final Uint8List bytes;
  final String filename;
  final int receiptCount;
}

class ExportService {
  ExportService({required this.repo, required this.fx, required this.collab});
  final ReceiptRepository repo;
  final FxService fx;
  final CollabService? collab;

  Future<ExportFile> build(DateTime from, DateTime to, String baseCurrency) async {
    final receipts = await repo.receiptsBetween(from, to);
    final items = await repo.itemsFor(receipts.map((r) => r.id));
    final cats = await repo.categories();
    final bytes = buildWorkbook(
      receipts: receipts,
      items: items,
      categoryNames: {for (final c in cats) c.id: c.name},
      baseCurrency: baseCurrency,
      perUsd: fx.rates,
    );
    final f = DateFormat('yyyy-MM-dd');
    final last = to.subtract(const Duration(days: 1));
    return ExportFile(bytes, 'receipts_${f.format(from)}_to_${f.format(last)}.xlsx', receipts.length);
  }

  /// Opens the share sheet: Mail, Messages, Google Drive, Files, and so on.
  Future<ShareResult> share(ExportFile file) async {
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, file.filename);
    await File(path).writeAsBytes(file.bytes, flush: true);
    return SharePlus.instance.share(ShareParams(
      files: [
        XFile(path,
            mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'),
      ],
      subject: 'Receipts export',
      text: 'Receipts export (${file.receiptCount} receipts)',
    ));
  }

  Future<void> email(ExportFile file, String to) async {
    final c = collab;
    if (c == null) throw Exception('Sign in to send email.');
    await c.emailExport(
      to: to,
      filename: file.filename,
      base64File: base64Encode(file.bytes),
      summary: '${file.receiptCount} receipts',
    );
  }
}
