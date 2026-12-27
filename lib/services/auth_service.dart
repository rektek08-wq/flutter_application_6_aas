import 'package:supabase_flutter/supabase_flutter.dart';

/// Pembungkus operasi Supabase Auth: daftar, masuk, dan keluar.
class AuthService {
  AuthService(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Mendaftarkan akun baru. Nama lengkap dikirim lewat metadata agar trigger
  /// `handle_new_user` mengisinya ke `profiles.full_name`.
  ///
  /// Mengembalikan `true` bila langsung mendapat sesi (konfirmasi email mati),
  /// atau `false` bila pengguna harus memverifikasi email lebih dulu.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: <String, dynamic>{'full_name': fullName.trim()},
    );
    return response.session != null;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
