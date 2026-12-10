import 'dart:typed_data';

enum LlmProvider {
  anthropic('Claude (Anthropic)', 'claude-opus-5-5', [
    'claude-opus-5-5',
    'claude-sonnet-5-5',
    'claude-haiku-5-5',
  ]),
  openai('OpenAI', 'gpt-6.2-sol', [
    'gpt-6.2-sol',
    'gpt-6.2-astra',
    'gpt-6-luna',
  ]),
  deepseek('DeepSeek', 'deepseek-flash', [
    'deepseek-flash',
  ]);

  const LlmProvider(this.label, this.defaultModel, this.suggestedModels);
  final String label;
  final String defaultModel;
  final List<String> suggestedModels;

  String get companyName => switch (this) {
        anthropic => 'Anthropic',
        openai => 'OpenAI',
        deepseek => 'DeepSeek',
      };

  String get shortLabel => switch (this) {
        anthropic => 'Claude',
        openai => 'OpenAI',
        deepseek => 'DeepSeek',
      };

  String get keyHint => switch (this) {
        anthropic => 'sk-ant-…',
        _ => 'sk-…',
      };

  /// DeepSeek's API takes images but not PDFs.
  bool get readsPdf => this != deepseek;

  static LlmProvider fromName(String? name) =>
      LlmProvider.values.firstWhere((p) => p.name == name, orElse: () => anthropic);
}

/// A receipt file ready to send: a JPEG/PNG/WebP image or a PDF.
class ReceiptDocument {
  ReceiptDocument({required this.bytes, required this.mimeType});
  final Uint8List bytes;
  final String mimeType;

  bool get isPdf => mimeType == 'application/pdf';
}

class LlmException implements Exception {
  LlmException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  bool get isAuth => statusCode == 401 || statusCode == 403;

  @override
  String toString() => message;
}

abstract class ReceiptLlmClient {
  /// Returns the JSON text of the extracted receipt.
  Future<String> extract({
    required ReceiptDocument document,
    required String systemPrompt,
    required Map<String, dynamic> schema,
  });
}
