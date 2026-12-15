import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'data/db.dart';
import 'data/receipt_repository.dart';
import 'data/settings_store.dart';
import 'services/archive_service.dart';
import 'services/backup_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/store_service.dart';
import 'services/collab_service.dart';
import 'services/export/export_service.dart';
import 'services/extraction_service.dart';
import 'services/fx_service.dart';
import 'services/llm/llm.dart';
import 'services/sync_service.dart';

/// Overridden in main() once SharedPreferences is loaded.
final sharedPrefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

/// Whose receipts are open: the signed-in user's id, or 'local' without an
/// account. Only changes when a different person signs in.
final dbAccountProvider = Provider<String>((ref) => ref.watch(currentUserProvider)?.id ?? 'local');

/// Each account on this phone has its own receipts database, so someone
/// signing in on a shared phone doesn't see (or add to) another person's
/// receipts.
final dbProvider = Provider<AppDatabase>((ref) {
  final name = dbNameFor(ref.read(sharedPrefsProvider), ref.watch(dbAccountProvider));
  final db = AppDatabase.named(name);
  ref.onDispose(db.close);
  return db;
});

/// The original 'expenses' database belongs to the first account that opens
/// it after this change (people using the app without an account keep it when
/// they sign in). Anyone else gets `expenses_<user id>`.
String dbNameFor(SharedPreferences prefs, String account) {
  const key = 'db.legacyOwner';
  final owner = prefs.getString(key);
  if (owner == null || (owner == 'local' && account != 'local')) {
    prefs.setString(key, account);
    return 'expenses';
  }
  return owner == account ? 'expenses' : 'expenses_$account';
}

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore(ref.watch(sharedPrefsProvider)));

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsStoreProvider).load();

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await ref.read(settingsStoreProvider).save(state);
  }

  Future<void> setProvider(LlmProvider p) => update((s) => s.copyWith(provider: p));
  Future<void> setBaseCurrency(String c) => update((s) => s.copyWith(baseCurrency: c));
  Future<void> setModel(LlmProvider p, String m) => update((s) => s.copyWith(models: {...s.models, p: m}));
  Future<void> setConsent(LlmProvider p, bool v) =>
      update((s) => s.copyWith(aiConsent: v ? {...s.aiConsent, p} : ({...s.aiConsent}..remove(p))));
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

final repoProvider = Provider<ReceiptRepository>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  final account = ref.watch(dbAccountProvider);
  return ReceiptRepository(
    ref.watch(dbProvider),
    // Cloud sync deletes it on other phones too.
    onDeleted: (id) {
      if (prefs.getString(storageModeKey(account)) == 'cloud') {
        CloudSyncService.recordDelete(prefs, account, id);
      }
    },
  );
});

/// Overridden in main() after the cache is loaded.
final fxProvider = Provider<FxService>((ref) => throw UnimplementedError());

/// Bumped whenever new exchange rates arrive so totals recompute.
class FxVersion extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final fxVersionProvider = NotifierProvider<FxVersion, int>(FxVersion.new);

final supabaseProvider = Provider<SupabaseClient?>(
  (ref) => Env.hasSupabase ? Supabase.instance.client : null,
);

final authStateProvider = StreamProvider<AuthState?>((ref) {
  final sb = ref.watch(supabaseProvider);
  if (sb == null) return Stream.value(null);
  return sb.auth.onAuthStateChange;
});

/// Using the app without an account: everything stays on this device,
/// invites and shared receipts are off. Signing in later keeps local data.
class LocalMode extends Notifier<bool> {
  @override
  bool build() => ref.watch(sharedPrefsProvider).getBool('localMode') ?? false;

  Future<void> set(bool value) async {
    state = value;
    await ref.read(sharedPrefsProvider).setBool('localMode', value);
  }
}

final localModeProvider = NotifierProvider<LocalMode, bool>(LocalMode.new);

/// UI language override. Null follows the phone's language.
class AppLocale extends Notifier<String?> {
  static const supported = ['en', 'es', 'zh', 'ja'];

  @override
  String? build() => ref.watch(sharedPrefsProvider).getString('locale');

  Future<void> set(String? code) async {
    final prefs = ref.read(sharedPrefsProvider);
    code == null ? await prefs.remove('locale') : await prefs.setString('locale', code);
    state = code;
  }
}

final localeProvider = NotifierProvider<AppLocale, String?>(AppLocale.new);

final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider)?.auth.currentUser;
});

final collabProvider = Provider<CollabService?>((ref) {
  final sb = ref.watch(supabaseProvider);
  final user = ref.watch(currentUserProvider);
  return sb == null || user == null ? null : CollabService(sb);
});

final extractionProvider = Provider<ExtractionService>(
  (ref) => ExtractionService(
    repo: ref.watch(repoProvider),
    settingsStore: ref.watch(settingsStoreProvider),
    settings: () => ref.read(settingsProvider),
    convert: ref.watch(fxProvider).convert,
  ),
);

final syncProvider = Provider<SyncService?>((ref) {
  final collab = ref.watch(collabProvider);
  if (collab == null) return null;
  return SyncService(
    collab: collab,
    repo: ref.watch(repoProvider),
    extraction: ref.watch(extractionProvider),
  );
});

final exportProvider = Provider<ExportService>(
  (ref) => ExportService(repo: ref.watch(repoProvider), fx: ref.watch(fxProvider)),
);

final categoriesProvider = StreamProvider<List<Category>>((ref) => ref.watch(repoProvider).watchCategories());

final categoryMapProvider = Provider<Map<String, Category>>((ref) {
  final cats = ref.watch(categoriesProvider).value ?? const [];
  return {for (final c in cats) c.id: c};
});

class SelectedMonth extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void previous() => state = DateTime(state.year, state.month - 1);
  void next() => state = DateTime(state.year, state.month + 1);
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, DateTime>(SelectedMonth.new);

final monthReceiptsProvider = StreamProvider<List<Receipt>>((ref) {
  final m = ref.watch(selectedMonthProvider);
  return ref.watch(repoProvider).watchReceipts(from: m, to: DateTime(m.year, m.month + 1));
});

/// Last six months up to the selected month, for the trend chart.
final trendReceiptsProvider = StreamProvider<List<Receipt>>((ref) {
  final m = ref.watch(selectedMonthProvider);
  return ref
      .watch(repoProvider)
      .watchReceipts(from: DateTime(m.year, m.month - 5), to: DateTime(m.year, m.month + 1));
});

final allReceiptsProvider = StreamProvider<List<Receipt>>(
  (ref) => ref.watch(repoProvider).watchReceipts(includeRejected: true),
);

final myLedgerProvider = FutureProvider((ref) async {
  final c = ref.watch(collabProvider);
  return c?.myLedger();
});

final membersProvider = FutureProvider<List<Member>>((ref) async {
  final c = ref.watch(collabProvider);
  final ledger = await ref.watch(myLedgerProvider.future);
  if (c == null || ledger == null) return const [];
  return c.members(ledger.id);
});

final submissionsProvider = FutureProvider<List<Submission>>((ref) async {
  final c = ref.watch(collabProvider);
  final ledger = await ref.watch(myLedgerProvider.future);
  if (c == null || ledger == null) return const [];
  return c.submissionsFor(ledger.id);
});

/// Shared receipts waiting for the owner's approval (badge on Sharing).
final pendingApprovalCountProvider = Provider<int>(
  (ref) => (ref.watch(submissionsProvider).value ?? const []).where((s) => s.isPending).length,
);

final sharedWithMeProvider = FutureProvider<List<Ledger>>((ref) async {
  final c = ref.watch(collabProvider);
  return c == null ? const [] : c.sharedWithMe();
});

final archiveProvider = Provider<ArchiveService?>((ref) {
  final sb = ref.watch(supabaseProvider);
  final user = ref.watch(currentUserProvider);
  return sb == null || user == null ? null : ArchiveService(sb, ref.watch(repoProvider));
});

/// Whether the paid cloud archive is active for this account.
final archiveEntitledProvider = FutureProvider<bool>((ref) async {
  final a = ref.watch(archiveProvider);
  if (a == null) return false;
  try {
    return await a.isEntitled();
  } catch (_) {
    return false;
  }
});

/// Receipts I sent to accounts I was invited into.
final mySubmissionsProvider = FutureProvider<List<Submission>>((ref) async {
  final c = ref.watch(collabProvider);
  return c == null ? const [] : c.mySubmissions();
});

final backupProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(dbProvider), ref.watch(sharedPrefsProvider)),
);

/// True when there are receipts and no backup in the last 30 days.
final backupDueProvider = FutureProvider<bool>((ref) {
  ref.watch(allReceiptsProvider);
  return ref.watch(backupProvider).isDue();
});

/// Where this account keeps its receipts: 'phone' (free) or 'cloud' (paid).
String storageModeKey(String account) => 'storage.mode.$account';

class StorageMode extends Notifier<String> {
  @override
  String build() =>
      ref.watch(sharedPrefsProvider).getString(storageModeKey(ref.watch(dbAccountProvider))) ?? 'phone';

  bool get isCloud => state == 'cloud';

  Future<void> set(String mode) async {
    await ref.read(sharedPrefsProvider).setString(storageModeKey(ref.read(dbAccountProvider)), mode);
    state = mode;
  }
}

final storageModeProvider = NotifierProvider<StorageMode, String>(StorageMode.new);

/// Plan and storage use, from the server.
final cloudUsageProvider = FutureProvider<CloudUsage?>((ref) async {
  final a = ref.watch(archiveProvider);
  if (a == null) return null;
  try {
    return await a.usage();
  } catch (_) {
    return null;
  }
});

final cloudSyncProvider = Provider<CloudSyncService?>((ref) {
  final sb = ref.watch(supabaseProvider);
  final archive = ref.watch(archiveProvider);
  if (sb == null || archive == null) return null;
  return CloudSyncService(
    db: ref.watch(dbProvider),
    repo: ref.watch(repoProvider),
    prefs: ref.watch(sharedPrefsProvider),
    account: ref.watch(dbAccountProvider),
    remote: SupabaseCloudRemote(sb, archive),
  );
});

final storeProvider = Provider<StoreService?>((ref) {
  final sb = ref.watch(supabaseProvider);
  if (sb == null || ref.watch(dbAccountProvider) == 'local') return null;
  final s = StoreService(sb);
  // Listen for store purchases only when they're switched on.
  if (Env.storePurchases) s.start();
  ref.onDispose(s.dispose);
  return s;
});
