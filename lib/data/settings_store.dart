import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/llm/llm.dart';

class AppSettings {
  const AppSettings({
    required this.baseCurrency,
    required this.provider,
    required this.models,
    required this.exportEmail,
    required this.aiConsent,
  });

  final String baseCurrency;
  final LlmProvider provider;
  final Map<LlmProvider, String> models;
  final String? exportEmail;

  /// Providers the user has agreed to send receipt images to.
  final Set<LlmProvider> aiConsent;

  String modelFor(LlmProvider p) => models[p] ?? p.defaultModel;

  AppSettings copyWith({
    String? baseCurrency,
    LlmProvider? provider,
    Map<LlmProvider, String>? models,
    String? exportEmail,
    Set<LlmProvider>? aiConsent,
  }) =>
      AppSettings(
        baseCurrency: baseCurrency ?? this.baseCurrency,
        provider: provider ?? this.provider,
        models: models ?? this.models,
        exportEmail: exportEmail ?? this.exportEmail,
        aiConsent: aiConsent ?? this.aiConsent,
      );
}

/// Plain settings in SharedPreferences; API keys in the Keychain / Keystore.
class SettingsStore {
  SettingsStore(this._prefs, [FlutterSecureStorage? secure])
      : _secure = secure ?? const FlutterSecureStorage();

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  AppSettings load() => AppSettings(
        baseCurrency: _prefs.getString('baseCurrency') ?? 'USD',
        provider: LlmProvider.fromName(_prefs.getString('provider')),
        models: {
          for (final p in LlmProvider.values)
            if (_prefs.getString('model.${p.name}') != null)
              p: _prefs.getString('model.${p.name}')!,
        },
        exportEmail: _prefs.getString('exportEmail'),
        aiConsent: {
          for (final p in LlmProvider.values)
            if (_prefs.getBool('consent.${p.name}') ?? false) p,
        },
      );

  Future<void> save(AppSettings s) async {
    await _prefs.setString('baseCurrency', s.baseCurrency);
    await _prefs.setString('provider', s.provider.name);
    for (final e in s.models.entries) {
      await _prefs.setString('model.${e.key.name}', e.value);
    }
    if (s.exportEmail != null) await _prefs.setString('exportEmail', s.exportEmail!);
    for (final p in LlmProvider.values) {
      await _prefs.setBool('consent.${p.name}', s.aiConsent.contains(p));
    }
  }

  Future<String?> apiKey(LlmProvider p) => _secure.read(key: 'apikey.${p.name}');

  Future<void> setApiKey(LlmProvider p, String? key) => key == null || key.isEmpty
      ? _secure.delete(key: 'apikey.${p.name}')
      : _secure.write(key: 'apikey.${p.name}', value: key.trim());

  DateTime? get lastFxFetch {
    final ms = _prefs.getInt('fx.fetchedAt');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastFxFetch(DateTime t) =>
      _prefs.setInt('fx.fetchedAt', t.millisecondsSinceEpoch);

  Future<void> wipe() async {
    await _prefs.clear();
    await _secure.deleteAll();
  }
}
