import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:alarm_task_reminder/core/config/app_config.dart';
import 'package:alarm_task_reminder/data/models/completion_log.dart';
import 'package:alarm_task_reminder/data/models/reminder.dart';
import 'package:alarm_task_reminder/data/models/user_profile.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;

  bool get isReady => _initialized && AppConfig.isSupabaseConfigured;

  Future<void> init() async {
    if (!AppConfig.isSupabaseConfigured || _initialized) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
    _initialized = true;
  }

  SupabaseClient? get clientOrNull => _initialized ? Supabase.instance.client : null;

  User? get currentUser => clientOrNull?.auth.currentUser;

  Stream<AuthState> get authStateChanges =>
      clientOrNull?.auth.onAuthStateChange ?? const Stream.empty();

  // ---------------------------------------------------------------------------
  // Autentikasi Email/Password & Google Sign-In
  // ---------------------------------------------------------------------------

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    return client.auth.signInWithPassword(email: email, password: password);
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final client = _requireClient();
    return client.auth.signUp(
      email: email,
      password: password,
      data: displayName != null && displayName.trim().isNotEmpty
          ? {'full_name': displayName.trim()}
          : null,
    );
  }

  Future<AuthResponse> signInWithGoogle() async {
    final client = _requireClient();
    if (!AppConfig.isGoogleSignInConfigured) {
      throw const AuthException(
        'GOOGLE_WEB_CLIENT_ID belum dikonfigurasi pada build ini.',
      );
    }

    final googleSignIn = GoogleSignIn(
      serverClientId: AppConfig.googleWebClientId,
      scopes: const ['email', 'profile'],
    );

    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthException('Login Google dibatalkan oleh pengguna.');
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if (idToken == null) {
      throw const AuthException('ID Token Google tidak ditemukan.');
    }

    return client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  Future<void> signOut() async {
    final client = clientOrNull;
    if (client == null) return;
    try {
      if (AppConfig.isGoogleSignInConfigured) {
        final googleSignIn = GoogleSignIn(
          serverClientId: AppConfig.googleWebClientId,
        );
        if (await googleSignIn.isSignedIn()) {
          await googleSignIn.signOut();
        }
      }
    } catch (_) {
      // Abaikan error signOut Google jika tidak login lewat Google.
    }
    await client.auth.signOut();
  }

  // ---------------------------------------------------------------------------
  // Operasi Tabel Cloud (Profiles, Reminders, Completion Logs)
  // ---------------------------------------------------------------------------

  Future<UserProfile?> fetchProfile(String userId) async {
    final client = _requireClient();
    final data = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return UserProfile.fromSupabaseJson(data);
  }

  Future<void> updateDefaultSnooze(String userId, int minutes) async {
    final client = _requireClient();
    await client.from('profiles').update({
      'default_snooze_minutes': minutes,
    }).eq('id', userId);
  }

  Future<void> upsertReminders(List<Reminder> reminders, String userId) async {
    if (reminders.isEmpty) return;
    final client = _requireClient();
    final payload = reminders.map((r) => r.toSupabaseJson(userId)).toList();
    await client.from('reminders').upsert(payload, onConflict: 'id');
  }

  Future<List<Map<String, dynamic>>> fetchAllReminders(String userId) async {
    final client = _requireClient();
    final response = await client
        .from('reminders')
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> upsertCompletionLogs(
    List<CompletionLog> logs,
    String userId,
  ) async {
    if (logs.isEmpty) return;
    final client = _requireClient();
    final payload = logs.map((l) => l.toSupabaseJson(userId)).toList();
    await client.from('completion_logs').upsert(payload, onConflict: 'id');
  }

  Future<List<Map<String, dynamic>>> fetchAllCompletionLogs(
    String userId,
  ) async {
    final client = _requireClient();
    final response = await client
        .from('completion_logs')
        .select()
        .eq('user_id', userId)
        .order('completed_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  SupabaseClient _requireClient() {
    final client = clientOrNull;
    if (client == null) {
      throw const AuthException(
        'Supabase belum dikonfigurasi. Jalankan dengan --dart-define SUPABASE_URL dan SUPABASE_ANON_KEY.',
      );
    }
    return client;
  }
}
