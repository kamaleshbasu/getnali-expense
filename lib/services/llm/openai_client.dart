import 'dart:convert';

import 'package:http/http.dart' as http;

import 'llm.dart';

/// Calls the OpenAI Responses API with structured outputs, using the user's key.
class OpenAiClient implements ReceiptLlmClient {
  OpenAiClient({required this.apiKey, required this.model, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String apiKey;
  final String model;
  final http.Client _http;

  static final _endpoint = Uri.parse('https://api.openai.com/v1/responses');

  @override
  Future<String> extract({
    required ReceiptDocument document,
    required String systemPrompt,
    required Map<String, dynamic> schema,
  }) async {
    final dataUrl = 'data:${document.mimeType};base64,${base64Encode(document.bytes)}';
    final fileBlock = document.isPdf
        ? {'type': 'input_file', 'filename': 'receipt.pdf', 'file_data': dataUrl}
        : {'type': 'input_image', 'image_url': dataUrl, 'detail': 'high'};

    final body = {
      'model': model,
      'instructions': systemPrompt,
      'input': [
        {
          'role': 'user',
          'content': [
            fileBlock,
            {'type': 'input_text', 'text': 'Extract this receipt.'},
          ],
        },
      ],
      'text': {
        'format': {
          'type': 'json_schema',
          'name': 'receipt',
          'strict': true,
          'schema': schema,
        },
      },
      'store': false,
    };

    final res = await _http
        .post(
          _endpoint,
          headers: {
            'authorization': 'Bearer $apiKey',
            'content-type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(minutes: 3));

    Map<String, dynamic>? json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {}
    if (res.statusCode != 200) {
      final msg = (json?['error'] as Map?)?['message'] ?? 'HTTP ${res.statusCode}';
      throw LlmException('OpenAI: $msg', statusCode: res.statusCode);
    }

    final buffer = StringBuffer();
    for (final item in (json?['output'] as List?) ?? const []) {
      if (item is! Map || item['type'] != 'message') continue;
      for (final c in (item['content'] as List?) ?? const []) {
        if (c is Map && c['type'] == 'refusal') {
          throw LlmException('OpenAI declined to read this file.');
        }
        if (c is Map && c['type'] == 'output_text') buffer.write(c['text']);
      }
    }
    if (buffer.isEmpty) throw LlmException('OpenAI returned no data.');
    return buffer.toString();
  }
}
