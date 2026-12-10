import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/db.dart';
import '../../data/receipt_repository.dart';
import '../fx_service.dart';
import 'accounting_export.dart';
import 'xlsx_export.dart';

class ExportFile {
  ExportFile(this.bytes, this.filename, this.mimeType);
  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

class ExportBundle {
  ExportBundle(this.files, this.receiptCount, {this.skipped = 0, this.missingImages = 0});
  final List<ExportFile> files;
  final int receiptCount;

  /// Left out of the export because no exchange rate was available.
  final int skipped;

  /// Receipts whose image is not on this phone (archived or never stored).
  final int missingImages;
}

class ExportService {
  ExportService({required this.repo, required this.fx});
  final ReceiptRepository repo;
  final FxService fx;

  Future<ExportBundle> build({
    required DateTime from,
    required DateTime to,
    required String baseCurrency,
    ExportFormat format = ExportFormat.excel,
    AccountMapping? mapping,
    bool includeImages = false,
  }) async {
    final receipts = await repo.receiptsBetween(from, to);
    final cats = await repo.categories();
    final names = {for (final c in cats) c.id: c.name};
    final f = DateFormat('yyyy-MM-dd');
    final stem =
        'receipts_${format.name}_${f.format(from)}_to_${f.format(to.subtract(const Duration(days: 1)))}';

    final files = <ExportFile>[];
    var skipped = 0;
    if (format == ExportFormat.excel) {
      final items = await repo.itemsFor(receipts.map((r) => r.id));
      files.add(
        ExportFile(
          buildWorkbook(
            receipts: receipts,
            items: items,
            categoryNames: names,
            baseCurrency: baseCurrency,
            perUsd: fx.rates,
          ),
          '$stem.xlsx',
          format.mimeType,
        ),
      );
    } else {
      final out = buildAccountingFile(
        format: format,
        receipts: receipts,
        categoryNames: names,
        mapping: mapping ?? AccountMapping.defaults(format),
        baseCurrency: baseCurrency,
        perUsd: fx.rates,
      );
      skipped = out.skipped;
      files.add(ExportFile(out.bytes, '$stem.${format.extension}', format.mimeType));
    }

    var missing = 0;
    if (includeImages) {
      final (zip, m) = await _zipImages(receipts);
      missing = m;
      if (zip != null) files.add(ExportFile(zip, '${stem}_images.zip', 'application/zip'));
    }
    return ExportBundle(files, receipts.length, skipped: skipped, missingImages: missing);
  }

  /// Images named by [receiptRef], so each one matches its row in the CSV.
  Future<(Uint8List?, int)> _zipImages(List<Receipt> receipts) async {
    final archive = Archive();
    var missing = 0;
    for (final r in receipts) {
      final path = r.imagePath;
      if (path == null || !File(path).existsSync()) {
        missing++;
        continue;
      }
      final ext = p.extension(path).replaceFirst('.', '');
      final bytes = await File(path).readAsBytes();
      archive.addFile(ArchiveFile('${receiptRef(r)}.${ext.isEmpty ? 'jpg' : ext}', bytes.length, bytes));
    }
    if (archive.files.isEmpty) return (null, missing);
    return (Uint8List.fromList(ZipEncoder().encode(archive)!), missing);
  }

  /// Opens the OS share sheet: any mail app (Gmail, Proton, Zoho, Apple Mail…),
  /// Google Drive, Files, messaging apps, and so on.
  Future<ShareResult> share(ExportBundle bundle) async {
    final dir = await getTemporaryDirectory();
    final xfiles = <XFile>[];
    for (final f in bundle.files) {
      final path = p.join(dir.path, f.filename);
      await File(path).writeAsBytes(f.bytes, flush: true);
      xfiles.add(XFile(path, mimeType: f.mimeType));
    }
    return SharePlus.instance.share(
      ShareParams(
        files: xfiles,
        subject: 'Receipts export',
        text: 'Receipts export (${bundle.receiptCount} receipts)',
      ),
    );
  }
}
