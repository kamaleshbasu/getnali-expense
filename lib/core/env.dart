/// Build-time configuration, passed with --dart-define or --dart-define-from-file.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Link included in invite emails (App Store / Play Store / landing page).
  static const appLink = String.fromEnvironment(
    'APP_LINK',
    defaultValue: 'https://expenses.getnali.com',
  );

  /// App Store / Google Play subscriptions for Cloud. Off for now: Cloud is
  /// given out with promo codes only. Build with STORE_PURCHASES=true to show
  /// the plans, Restore purchases and Manage subscription.
  static const storePurchases = bool.fromEnvironment('STORE_PURCHASES');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
