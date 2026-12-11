import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import '../data/db.dart';
import '../data/receipt_repository.dart';
import '../data/settings_store.dart';
import '../domain/extracted_receipt.dart';
import 'llm/anthropic_client.dart';
import 'llm/deepseek_client.dart';
import 'capture_date.dart';
import 'llm/llm.dart';
import 'llm/openai_client.dart';

class MissingApiKeyException implements Exception {
  MissingApiKeyException(this.provider);
  final LlmProvider provider;
  @override
  String toString() => 'Add your ${provider.companyName} API key in Settings first.';
}

class MissingConsentException implements Exception {
  MissingConsentException(this.provider);
  final LlmProvider provider;
}

/// Turns a photo, screenshot or PDF into a saved receipt.
class ExtractionService {
  ExtractionService({
    required this.repo,
    required this.settingsStore,
    required this.settings,
    this.convert,
    ReceiptLlmClient Function(LlmProvider, String key, String model)? clientFactory,
  }) : _clientFactory = clientFactory ?? _defaultClient;

  final ReceiptRepository repo;
  final SettingsStore settingsStore;
  final AppSettings Function() settings;

  /// Today's exchange rate, frozen onto each new receipt.
  final double? Function(double amount, String from, String to)? convert;
  final ReceiptLlmClient Function(LlmProvider, String, String) _clientFactory;

  static const maxPdfBytes = 20 * 1024 * 1024;

  static ReceiptLlmClient _defaultClient(LlmProvider p, String key, String model) => switch (p) {
    LlmProvider.anthropic => AnthropicClient(apiKey: key, model: model),
    LlmProvider.openai => OpenAiClient(apiKey: key, model: model),
    LlmProvider.deepseek => DeepSeekClient(apiKey: key, model: model),
  };

  /// Every receipt found in [doc]. Several receipts can share one photo or PDF.
  Future<List<ExtractedReceipt>> extractOnly(ReceiptDocument doc) async {
    final s = settings();
    final provider = s.provider;
    if (!s.aiConsent.contains(provider)) throw MissingConsentException(provider);
    final key = await settingsStore.apiKey(provider);
    if (key == null || key.isEmpty) throw MissingApiKeyException(provider);

    final cats = await repo.categories();
    final names = cats.map((c) => c.name).toList();
    final client = _clientFactory(provider, key, s.modelFor(provider));
    final json = await client.extract(
      document: doc,
      systemPrompt: extractionPrompt(categoryNames: names, baseCurrency: s.baseCurrency),
      schema: receiptJsonSchema(names),
    );
    final all = ExtractedReceipt.parseAll(json);
    // Drop "other" entries when real receipts were found next to them.
    final real = all.where((x) => x.isReceipt).toList();
    return real.isNotEmpty ? real : all.take(1).toList();
  }

  /// Prepares, extracts and saves. Returns the new receipt ids, one per
  /// receipt found; they share the stored image or PDF.
  ///
  /// [fileName] and [lastModified] help date receipts that print no date.
  Future<List<String>> process(
    Uint8List bytes,
    String mimeType, {
    ReceiptOrigin origin = const ReceiptOrigin(source: 'camera'),
    String? fileName,
    DateTime? lastModified,
  }) async {
    // Read EXIF before prepare(), which re-encodes and drops it.
    final fallback = captureDate(bytes: bytes, fileName: fileName, lastModified: lastModified);
    final doc = await prepare(bytes, mimeType);
    final found = await extractOnly(doc);
    final s = settings();
    final path = await repo.storeFile(doc.bytes, doc.isPdf ? 'pdf' : _ext(doc.mimeType));
    final List<Category> cats = await repo.categories();
    final ids = <String>[];
    for (var i = 0; i < found.length; i++) {
      ids.add(
        await repo.saveExtracted(
          x: found[i],
          baseCurrency: s.baseCurrency,
          origin: i == 0 ? origin : origin.part(i + 1),
          categories: cats,
          filePath: path,
          mimeType: doc.mimeType,
          provider: s.provider.name,
          model: s.modelFor(s.provider),
          fallbackDate: fallback,
          convert: convert,
          partNote: found.length > 1 ? 'Receipt ${i + 1} of ${found.length} in this file.' : null,
        ),
      );
    }
    return ids;
  }

  /// Shrinks images to at most 2400px on the long edge (about 3 MP) as JPEG.
  /// PDFs are sent as they are.
  static Future<ReceiptDocument> prepare(Uint8List bytes, String mimeType) async {
    if (mimeType == 'application/pdf') {
      if (bytes.length > maxPdfBytes) {
        throw LlmException('That PDF is over 20 MB. Try a smaller file.');
      }
      return ReceiptDocument(bytes: bytes, mimeType: mimeType);
    }
    final out = await compute(_shrink, bytes);
    if (out != null) return ReceiptDocument(bytes: out, mimeType: 'image/jpeg');
    const supported = {'image/jpeg', 'image/png', 'image/webp', 'image/gif'};
    if (supported.contains(mimeType)) {
      return ReceiptDocument(bytes: bytes, mimeType: mimeType);
    }
    throw LlmException("That image format can't be read. Try a JPEG or PNG.");
  }

  static String _ext(String mime) => switch (mime) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    _ => 'jpg',
  };
}

/// Long receipts are tall and narrow: capping only the long edge at 1600px
/// left their small print unreadable. Keep up to 2400px on the long edge and
/// about 3 megapixels in all, which every provider still accepts.
const shrinkMaxEdge = 2400;
const shrinkMaxPixels = 3200000;

Uint8List? _shrink(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final oriented = img.bakeOrientation(decoded);
  final (w, h) = shrinkSize(oriented.width, oriented.height);
  final resized = w == oriented.width ? oriented : img.copyResize(oriented, width: w, height: h);
  return Uint8List.fromList(img.encodeJpg(resized, quality: 90));
}

/// Target size for [_shrink]; never upscales.
(int, int) shrinkSize(int width, int height) {
  var scale = 1.0;
  final longEdge = width > height ? width : height;
  if (longEdge > shrinkMaxEdge) scale = shrinkMaxEdge / longEdge;
  final pixels = width * height * scale * scale;
  if (pixels > shrinkMaxPixels) scale *= math.sqrt(shrinkMaxPixels / pixels);
  if (scale >= 1) return (width, height);
  return ((width * scale).round(), (height * scale).round());
}

String mimeFromExtension(String name) {
  final n = name.toLowerCase();
  if (n.endsWith('.pdf')) return 'application/pdf';
  if (n.endsWith('.png')) return 'image/png';
  if (n.endsWith('.webp')) return 'image/webp';
  if (n.endsWith('.gif')) return 'image/gif';
  if (n.endsWith('.heic') || n.endsWith('.heif')) return 'image/heic';
  return 'image/jpeg';
}
