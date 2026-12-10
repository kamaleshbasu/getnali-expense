import 'dart:convert';
import 'dart:typed_data';

import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/services/llm/deepseek_client.dart';
import 'package:expenses/services/llm/llm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('DeepSeek sends image_url + json_object and puts the schema in the prompt', () async {
    late Map<String, dynamic> sent;
    final mock = MockClient((req) async {
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      expect(req.url.toString(), 'https://api.deepseek.com/chat/completions');
      expect(req.headers['authorization'], 'Bearer k');
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'finish_reason': 'stop',
              'message': {'role': 'assistant', 'content': '{"merchant":"A"}'},
            },
          ],
        }),
        200,
      );
    });
    final c = DeepSeekClient(apiKey: 'k', model: 'deepseek-flash', httpClient: mock);
    final out = await c.extract(
      document: ReceiptDocument(bytes: Uint8List(3), mimeType: 'image/jpeg'),
      systemPrompt: 'sys',
      schema: receiptJsonSchema(['Other']),
    );
    expect(jsonDecode(out)['merchant'], 'A');
    expect(sent['response_format'], {'type': 'json_object'});
    expect(sent['messages'][0]['content'], contains('"is_receipt"'));
    expect(sent['messages'][1]['content'][0]['type'], 'image_url');
  });

  test('DeepSeek refuses PDFs before calling the API', () async {
    var called = false;
    final c = DeepSeekClient(
      apiKey: 'k',
      model: 'deepseek-flash',
      httpClient: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      c.extract(
        document: ReceiptDocument(bytes: Uint8List(3), mimeType: 'application/pdf'),
        systemPrompt: '',
        schema: const {},
      ),
      throwsA(isA<LlmException>()),
    );
    expect(called, isFalse);
    expect(LlmProvider.deepseek.readsPdf, isFalse);
  });
}
