import 'dart:convert';

import 'package:http/http.dart' as http;

import 'llm.dart';

/// Calls DeepSeek's OpenAI-compatible Chat Completions API with the user's key.
/// DeepSeek has JSON mode (json_object) but not strict schemas, so the schema
/// is given in the prompt and the result is parsed and validated afterwards.
class DeepSeekClient implements ReceiptLlmClient {
  DeepSeekClient({required this.apiKey, required this.model, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String apiKey;
  final String model;
  final http.Client _http;

  static final _endpoint = Uri.parse('https://api.deepseek.com/chat/completions');

  @override
  Future<String> extract({
    required ReceiptDocument document,
    required String systemPrompt,
    required Map<String, dynamic> schema,
  }) async {
    if (document.isPdf) {
      throw LlmException(
          "DeepSeek can't read PDFs. Switch to Claude or OpenAI in Settings, or use a photo.");
    }
    final dataUrl = 'data:${document.mimeType};base64,${base64Encode(document.bytes)}';
    final body = {
      'model': model,
      'messages': [
        {
          'role': 'system',
          'content': '$systemPrompt\n'
              'Reply with one JSON object only, matching this JSON Schema exactly:\n'
              '${jsonEncode(schema)}',
        },
        {
          'role': 'user',
          'content': [
            {
              'type': 'image_url',
              'image_url': {'url': dataUrl, 'detail': 'high'},
            },
            {'type': 'text', 'text': 'Extract this receipt as JSON.'},
          ],
        },
      ],
      'response_format': {'type': 'json_object'},
      'max_tokens': 8000,
      'stream': false,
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
      throw LlmException('DeepSeek: $msg', statusCode: res.statusCode);
    }
    final choice = ((json?['choices'] as List?) ?? const []).cast<Map>().firstOrNull;
    final message = choice?['message'] as Map?;
    if (message?['refusal'] != null || choice?['finish_reason'] == 'content_filter') {
      throw LlmException('DeepSeek declined to read this file.');
    }
    if (choice?['finish_reason'] == 'length') {
      throw LlmException('The receipt was too long to read in one go.');
    }
    final text = (message?['content'] as String?)?.trim() ?? '';
    if (text.isEmpty) throw LlmException('DeepSeek returned no data.');
    return text;
  }
}
