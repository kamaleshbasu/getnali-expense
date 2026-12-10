/// Build-time configuration, passed with --dart-define or --dart-define-from-file.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Link included in invite emails (App Store / Play Store / landing page).
  static const appLink = String.fromEnvironment(
    'APP_LINK',
    defaultValue: 'https://getnali.com/expenses',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
