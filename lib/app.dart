import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'core/env.dart';
import 'l10n/l10n.dart';
import 'core/theme.dart';
import 'features/archive/archive_screen.dart';
import 'features/auth/sign_in_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/export/account_mapping_screen.dart';
import 'features/export/export_screen.dart';
import 'features/home/home_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/receipts/receipt_detail_screen.dart';
import 'features/receipts/receipts_list_screen.dart';
import 'features/review/sharing_screen.dart';
import 'features/settings/categories_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/settings/storage_screen.dart';
import 'providers.dart';
import 'services/export/accounting_export.dart';
import 'services/fx_service.dart';
import 'services/sync_service.dart';

class ExpensesApp extends ConsumerStatefulWidget {
  const ExpensesApp({super.key});
  @override
  ConsumerState<ExpensesApp> createState() => _ExpensesAppState();
}

class _ExpensesAppState extends ConsumerState<ExpensesApp> with WidgetsBindingObserver {
  late final GoRouter _router = _buildRouter();
  Timer? _fxTimer;
  final _refresh = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fxTimer = Timer.periodic(FxService.refreshEvery, (_) => _refreshFx());
    _refreshFx();
    // A local change (new, edited or deleted receipt) syncs a few seconds later.
    ref.listenManual(allReceiptsProvider, (_, _) {
      if (ref.read(storageModeProvider) != 'cloud') return;
      _cloudDebounce?.cancel();
      _cloudDebounce = Timer(const Duration(seconds: 5), _syncCloud);
    });
    // Purchases finished while the app was closed are replayed here.
    ref.listenManual(storeProvider, (_, _) {}, fireImmediately: true);
    ref.listenManual(authStateProvider, (_, next) {
      _refresh.value++;
      if (next.value?.session != null) {
        ref.read(localModeProvider.notifier).set(false);
        _afterSignIn();
      }
    });
    ref.listenManual(localModeProvider, (_, _) => _refresh.value++);
    ref.listenManual(settingsProvider.select((s) => s.baseCurrency), (_, _) => _refreshFx());
    if (ref.read(currentUserProvider) != null) _afterSignIn();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fxTimer?.cancel();
    _cloudDebounce?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshFx();
      _syncShared();
      _syncCloud();
    }
  }

  Future<void> _refreshFx() async {
    final fx = ref.read(fxProvider);
    final fresh = await fx.refreshIfStale();
    // Freeze a rate onto receipts that don't have one (older receipts,
    // edited currencies, a new base currency) so totals stop drifting.
    final base = ref.read(settingsProvider).baseCurrency;
    final frozen = await ref.read(repoProvider).freezeRates(base, fx.convert).catchError((_) => 0);
    if (fresh || frozen > 0) ref.read(fxVersionProvider.notifier).bump();
  }

  Future<void> _afterSignIn() async {
    try {
      await ref.read(collabProvider)?.claimInvites();
    } catch (_) {}
    ref.invalidate(sharedWithMeProvider);
    _syncShared();
    _syncCloud();
  }

  Timer? _cloudDebounce;

  /// Cloud plan only: push local changes and pull other phones' changes.
  Future<void> _syncCloud() async {
    if (ref.read(storageModeProvider) != 'cloud') return;
    final sync = ref.read(cloudSyncProvider);
    if (sync == null) return;
    try {
      await sync.sync();
    } catch (_) {
      // Offline or plan lapsed: try again next time.
    }
    ref.invalidate(cloudUsageProvider);
  }

  Future<void> _syncShared() async {
    final sync = ref.read(syncProvider);
    if (sync == null) return;
    await sync.importPending().catchError((_) => SyncResult());
    // Always refresh, so new receipts waiting for approval show on the badge.
    ref.invalidate(submissionsProvider);
  }

  GoRouter _buildRouter() => GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: _refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // Read the session straight from Supabase: a derived provider can lag one
      // frame behind the auth event, which left people on the sign-in screen
      // after a code that had in fact worked.
      final signedIn =
          !Env.hasSupabase ||
          ref.read(supabaseProvider)?.auth.currentUser != null ||
          ref.read(localModeProvider);
      if (!signedIn) return loc == '/sign-in' ? null : '/sign-in';
      final onboarded = ref.read(sharedPrefsProvider).getBool('onboarded') ?? false;
      if (!onboarded) return loc == '/welcome' ? null : '/welcome';
      if (loc == '/sign-in' || loc == '/welcome') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: '/welcome',
        builder: (_, _) => OnboardingScreen(onDone: () => _refresh.value++),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/receipts', builder: (_, _) => const ReceiptsListScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/sharing', builder: (_, _) => const SharingScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen())],
          ),
        ],
      ),
      GoRoute(
        path: '/receipt/:id',
        builder: (_, s) => ReceiptDetailScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(path: '/export', builder: (_, _) => const ExportScreen()),
          GoRoute(
            path: '/export/mapping/:format',
            builder: (_, s) => AccountMappingScreen(format: ExportFormat.values.byName(s.pathParameters['format']!)),
          ),
      GoRoute(path: '/categories', builder: (_, _) => const CategoriesScreen()),
      GoRoute(path: '/archive', builder: (_, _) => const ArchiveScreen()),
      GoRoute(path: '/storage', builder: (_, _) => const StorageScreen()),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final code = ref.watch(localeProvider);
    return MaterialApp.router(
      title: 'nali expenses',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: _router,
      locale: code == null ? null : Locale(code),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      // Keep DateFormat and NumberFormat in step with the UI language.
      builder: (context, child) {
        Intl.defaultLocale = Localizations.localeOf(context).toLanguageTag();
        return child!;
      },
    );
  }
}
