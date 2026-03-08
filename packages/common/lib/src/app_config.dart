abstract final class AppConfig {
  static const flavor = String.fromEnvironment('FLAVOR');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const dartFrogUrl = String.fromEnvironment('DART_FROG_URL');

  static bool get isDev => flavor == 'dev';
}
