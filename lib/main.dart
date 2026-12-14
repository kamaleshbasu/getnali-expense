import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'data/db.dart';
import 'data/settings_store.dart';
import 'providers.dart';
import 'services/fx_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Env.hasSupabase) {
    await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey);
  }

  final prefs = await SharedPreferences.getInstance();
  // Exchange rates are shared by every account on the phone, so they have
  // their own small database; receipts are opened per account (dbProvider).
  final fx = FxService(AppDatabase.named('fx'), SettingsStore(prefs));
  await fx.init();

  runApp(ProviderScope(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      fxProvider.overrideWithValue(fx),
    ],
    child: const ExpensesApp(),
  ));
}
