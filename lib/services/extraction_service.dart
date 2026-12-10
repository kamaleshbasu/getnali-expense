import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import '../data/db.dart';
import '../data/receipt_repository.dart';
import '../data/settings_store.dart';
import '../domain/extracted_receipt.dart';
import 'llm/anthropic_client.dart';
import 'llm/deepseek_client.dart';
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
    ReceiptLlmClient Function(LlmProvider, String key, String model)? clientFactory,
  }) : _clientFactory = clientFactory ?? _defaultClient;

  final ReceiptRepository repo;
  final SettingsStore settingsStore;
  final AppSettings Function() settings;
  final ReceiptLlmClient Function(LlmProvider, String, String) _clientFactory;

  static const maxPdfBytes = 20 * 1024 * 1024;

  static ReceiptLlmClient _defaultClient(LlmProvider p, String key, String model) =>
      switch (p) {
        LlmProvider.anthropic => AnthropicClient(apiKey: key, model: model),
        LlmProvider.openai => OpenAiClient(apiKey: key, model: model),
        LlmProvider.deepseek => DeepSeekClient(apiKey: key, model: model),
      };

  Future<ExtractedReceipt> extractOnly(ReceiptDocument doc) async {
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
    return ExtractedReceipt.parse(json);
  }

  /// Prepares, extracts and saves. Returns the new receipt id.
  Future<String> process(
    Uint8List bytes,
    String mimeType, {
    ReceiptOrigin origin = const ReceiptOrigin(source: 'camera'),
  }) async {
    final doc = await prepare(bytes, mimeType);
    final x = await extractOnly(doc);
    final s = settings();
    final path = await repo.storeFile(doc.bytes, doc.isPdf ? 'pdf' : _ext(doc.mimeType));
    final List<Category> cats = await repo.categories();
    return repo.saveExtracted(
      x: x,
      baseCurrency: s.baseCurrency,
      origin: origin,
      categories: cats,
      filePath: path,
      mimeType: doc.mimeType,
      provider: s.provider.name,
      model: s.modelFor(s.provider),
    );
  }

  /// Shrinks images to at most 1600px on the long edge as JPEG.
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

Uint8List? _shrink(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final oriented = img.bakeOrientation(decoded);
  const maxEdge = 1600;
  final longEdge = oriented.width > oriented.height ? oriented.width : oriented.height;
  final resized = longEdge <= maxEdge
      ? oriented
      : oriented.width >= oriented.height
          ? img.copyResize(oriented, width: maxEdge)
          : img.copyResize(oriented, height: maxEdge);
  return Uint8List.fromList(img.encodeJpg(resized, quality: 85));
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
