import 'dart:convert';
import 'dart:typed_data';

import 'package:expenses/domain/extracted_receipt.dart';
import 'package:expenses/services/llm/anthropic_client.dart';
import 'package:expenses/services/llm/llm.dart';
import 'package:expenses/services/llm/openai_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const sample = {
  'is_receipt': true,
  'merchant': 'Fresh Mart',
  'date': '2026-12-01',
  'currency': 'usd',
  'items': [
    {'name': 'Milk', 'quantity': 2, 'unit_price': 2.5, 'amount': 5.0, 'category': 'Groceries'},
    {'name': 'Bread', 'quantity': 1, 'unit_price': 3.0, 'amount': 3.0, 'category': 'Groceries'},
  ],
  'subtotal': 8.0,
  'taxes': [
    {'label': 'Sales tax', 'rate_percent': 8.875, 'amount': 0.71},
  ],
  'tip': 0,
  'discount': 0,
  'total': 8.71,
  'payment_method': 'Visa',
  'category': 'Groceries',
  'confidence': 0.95,
  'notes': '',
};

void main() {
  group('ExtractedReceipt', () {
    test('parses and normalises', () {
      final x = ExtractedReceipt.parse(jsonEncode(sample));
      expect(x.merchant, 'Fresh Mart');
      expect(x.currency, 'USD');
      expect(x.items, hasLength(2));
      expect(x.taxTotal, closeTo(0.71, 1e-9));
      expect(x.date, DateTime(2026, 12, 1));
      expect(x.validate(), isEmpty);
    });

    test('flags totals that do not add up', () {
      final bad = Map<String, dynamic>.from(sample)..['total'] = 20.0;
      final issues = ExtractedReceipt.parse(jsonEncode(bad)).validate();
      expect(issues.any((i) => i.contains("don't add up")), isTrue);
    });

    test('accepts tax-inclusive receipts', () {
      final incl = Map<String, dynamic>.from(sample)..['total'] = 8.0;
      expect(ExtractedReceipt.parse(jsonEncode(incl)).validate(), isEmpty);
    });

    test('flags non-receipts and missing dates', () {
      final m = Map<String, dynamic>.from(sample)
        ..['is_receipt'] = false
        ..['date'] = '';
      final issues = ExtractedReceipt.parse(jsonEncode(m)).validate();
      expect(issues, contains("This doesn't look like a receipt or payment."));
      expect(issues, contains('No date found. Using today.'));
    });
  });

  group('AnthropicClient', () {
    test('sends image + schema and reads the text block', () async {
      late Map<String, dynamic> sent;
      late Map<String, String> headers;
      final mock = MockClient((req) async {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        headers = req.headers;
        return http.Response(
          jsonEncode({
            'stop_reason': 'end_turn',
            'content': [
              {'type': 'text', 'text': jsonEncode(sample)},
            ],
          }),
          200,
        );
      });
      final c = AnthropicClient(apiKey: 'k', model: 'claude-opus-5-5', httpClient: mock);
      final out = await c.extract(
        document: ReceiptDocument(bytes: Uint8List.fromList([1, 2, 3]), mimeType: 'image/jpeg'),
        systemPrompt: 'sys',
        schema: receiptJsonSchema(['Groceries']),
      );
      expect(jsonDecode(out)['merchant'], 'Fresh Mart');
      expect(headers['x-api-key'], 'k');
      expect(sent['model'], 'claude-opus-5-5');
      expect(sent['output_config']['format']['type'], 'json_schema');
      expect(sent['fallbacks'], 'default');
      final content = sent['messages'][0]['content'] as List;
      expect(content.first['type'], 'image');
    });

    test('sends PDFs as document blocks and skips fallback on Haiku', () async {
      late Map<String, dynamic> sent;
      final mock = MockClient((req) async {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'stop_reason': 'end_turn', 'content': [{'type': 'text', 'text': '{}'}]}),
          200,
        );
      });
      final c = AnthropicClient(apiKey: 'k', model: 'claude-haiku-5-5', httpClient: mock);
      await c.extract(
        document: ReceiptDocument(bytes: Uint8List(4), mimeType: 'application/pdf'),
        systemPrompt: 's',
        schema: const {},
      );
      expect(sent['messages'][0]['content'][0]['type'], 'document');
      expect(sent.containsKey('fallbacks'), isFalse);
    });

    test('maps refusal and auth errors', () async {
      final refusal = AnthropicClient(
        apiKey: 'k',
        model: 'claude-opus-5-5',
        httpClient: MockClient((_) async =>
            http.Response(jsonEncode({'stop_reason': 'refusal', 'content': []}), 200)),
      );
      final doc = ReceiptDocument(bytes: Uint8List(1), mimeType: 'image/png');
      expect(() => refusal.extract(document: doc, systemPrompt: '', schema: const {}),
          throwsA(isA<LlmException>()));

      final auth = AnthropicClient(
        apiKey: 'bad',
        model: 'claude-opus-5-5',
        httpClient: MockClient((_) async => http.Response(
            jsonEncode({'error': {'message': 'invalid x-api-key'}}), 401)),
      );
      await expectLater(
        auth.extract(document: doc, systemPrompt: '', schema: const {}),
        throwsA(isA<LlmException>().having((e) => e.isAuth, 'isAuth', true)),
      );
    });
  });

  group('OpenAiClient', () {
    test('uses Responses API structured output', () async {
      late Map<String, dynamic> sent;
      final mock = MockClient((req) async {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
        expect(req.headers['authorization'], 'Bearer k');
        return http.Response(
          jsonEncode({
            'output': [
              {'type': 'reasoning'},
              {
                'type': 'message',
                'content': [
                  {'type': 'output_text', 'text': jsonEncode(sample)},
                ],
              },
            ],
          }),
          200,
        );
      });
      final c = OpenAiClient(apiKey: 'k', model: 'gpt-6.2-sol', httpClient: mock);
      final out = await c.extract(
        document: ReceiptDocument(bytes: Uint8List(3), mimeType: 'application/pdf'),
        systemPrompt: 'sys',
        schema: receiptJsonSchema(['Groceries']),
      );
      expect(jsonDecode(out)['total'], 8.71);
      expect(sent['text']['format']['strict'], true);
      expect(sent['input'][0]['content'][0]['type'], 'input_file');
      expect(sent['store'], false);
    });
  });
}

