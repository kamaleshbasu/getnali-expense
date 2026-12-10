import 'dart:convert';

import 'package:http/http.dart' as http;

import 'llm.dart';

/// Calls the Claude Messages API directly with the user's own key.
/// Dart has no official Anthropic SDK, so this uses raw HTTP.
class AnthropicClient implements ReceiptLlmClient {
  AnthropicClient({required this.apiKey, required this.model, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String apiKey;
  final String model;
  final http.Client _http;

  static final _endpoint = Uri.parse('https://api.anthropic.com/v1/messages');

  /// Server-side refusal fallback is offered on Opus/Sonnet/Fable, not Haiku.
  bool get _supportsFallback => !model.contains('haiku');

  @override
  Future<String> extract({
    required ReceiptDocument document,
    required String systemPrompt,
    required Map<String, dynamic> schema,
  }) async {
    final data = base64Encode(document.bytes);
    final fileBlock = document.isPdf
        ? {
            'type': 'document',
            'source': {'type': 'base64', 'media_type': 'application/pdf', 'data': data},
          }
        : {
            'type': 'image',
            'source': {'type': 'base64', 'media_type': document.mimeType, 'data': data},
          };

    final body = <String, dynamic>{
      'model': model,
      'max_tokens': 16000,
      'system': systemPrompt,
      'messages': [
        {
          'role': 'user',
          'content': [
            fileBlock,
            {'type': 'text', 'text': 'Extract this receipt.'},
          ],
        },
      ],
      'output_config': {
        'effort': 'low',
        'format': {'type': 'json_schema', 'schema': schema},
      },
      if (_supportsFallback) 'fallbacks': 'default',
    };

    final res = await _http
        .post(
          _endpoint,
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2026-10-21',
            if (_supportsFallback) 'anthropic-beta': 'server-side-fallback-2026-07-01',
            'content-type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(minutes: 3));

    final json = _decode(res.body);
    if (res.statusCode != 200) {
      final msg = (json?['error'] as Map?)?['message'] ?? 'HTTP ${res.statusCode}';
      throw LlmException('Claude: $msg', statusCode: res.statusCode);
    }
    final stop = json?['stop_reason'];
    if (stop == 'refusal') {
      throw LlmException('Claude declined to read this file.');
    }
    if (stop == 'max_tokens') {
      throw LlmException('The receipt was too long to read in one go.');
    }
    final content = (json?['content'] as List?) ?? const [];
    final text = content
        .whereType<Map>()
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'] as String)
        .join();
    if (text.isEmpty) throw LlmException('Claude returned no data.');
    return text;
  }

  Map<String, dynamic>? _decode(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
