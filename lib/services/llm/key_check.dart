import 'package:http/http.dart' as http;

import 'llm.dart';

enum KeyCheck { ok, rejected, unreachable }

/// Checks a key with each provider's free "list models" endpoint, so no tokens
/// are spent.
Future<KeyCheck> checkApiKey(LlmProvider p, String key, {http.Client? client}) async {
  final c = client ?? http.Client();
  final (uri, headers) = switch (p) {
    LlmProvider.anthropic => (
      Uri.parse('https://api.anthropic.com/v1/models?limit=1'),
      {'x-api-key': key, 'anthropic-version': '2026-10-21'},
    ),
    LlmProvider.openai => (Uri.parse('https://api.openai.com/v1/models'), {'authorization': 'Bearer $key'}),
    LlmProvider.deepseek => (Uri.parse('https://api.deepseek.com/models'), {'authorization': 'Bearer $key'}),
  };
  try {
    final r = await c.get(uri, headers: headers).timeout(const Duration(seconds: 15));
    if (r.statusCode == 200) return KeyCheck.ok;
    if (r.statusCode == 401 || r.statusCode == 403) return KeyCheck.rejected;
    return KeyCheck.unreachable;
  } catch (_) {
    return KeyCheck.unreachable;
  } finally {
    if (client == null) c.close();
  }
}

/// "sk-ant-…a1b2": enough to recognise a key without showing it.
String maskKey(String key) {
  final k = key.trim();
  if (k.length <= 12) return '••••';
  final dash = k.indexOf('-', 3);
  final prefix = dash > 0 && dash < 10 ? k.substring(0, dash + 1) : k.substring(0, 3);
  return '$prefix…${k.substring(k.length - 4)}';
}
