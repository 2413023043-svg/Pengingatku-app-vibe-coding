/// Konfigurasi runtime yang diinjeksi saat build menggunakan `--dart-define`
/// atau `--dart-define-from-file=.env.json`.
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  /// Bernilai true apabila kredensial Supabase valid telah disediakan.
  /// Jika false, aplikasi tetap berjalan normal dalam mode Guest/Lokal.
  static bool get isSupabaseConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  static bool get isGoogleSignInConfigured =>
      isSupabaseConfigured && googleWebClientId.isNotEmpty;
}
