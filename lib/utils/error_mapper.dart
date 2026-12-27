import 'package:supabase_flutter/supabase_flutter.dart';

/// Exception dengan pesan yang aman ditampilkan langsung ke pengguna.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => 'AppException: $message';
}

/// Mengubah error teknis (Supabase, jaringan, dll.) menjadi pesan Indonesia
/// yang jelas untuk ditampilkan di UI.
String mapErrorToMessage(Object error) {
  if (error is AppException) return error.message;

  if (error is PostgrestException) {
    switch (error.code) {
      case '23505':
        return 'Data yang sama sudah ada.';
      case '23503':
        return 'Data pendukung tidak ditemukan. Pastikan akunmu sudah lengkap.';
      case '23514':
        return 'Data belum memenuhi aturan. Periksa kembali isianmu.';
      case '42501':
        return 'Kamu tidak memiliki akses untuk tindakan ini.';
      case 'PGRST116':
        return 'Data tidak ditemukan.';
      case 'PGRST301':
      case 'PGRST303':
        return 'Sesi kamu sudah berakhir. Silakan masuk kembali.';
    }
    return 'Terjadi kesalahan pada server. Coba lagi beberapa saat.';
  }

  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials') ||
        message.contains('invalid_credentials')) {
      return 'Email atau password salah.';
    }
    if (message.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Cek kotak masuk emailmu.';
    }
    if (message.contains('user already registered') ||
        message.contains('already been registered')) {
      return 'Email sudah terdaftar. Silakan masuk.';
    }
    if (message.contains('password') &&
        (message.contains('at least') || message.contains('weak'))) {
      return 'Password terlalu lemah. Gunakan minimal 8 karakter.';
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
    }
    if (message.contains('failed host lookup') ||
        message.contains('socket') ||
        message.contains('network')) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
    }
    return 'Autentikasi gagal. Coba lagi.';
  }

  if (error is StorageException) {
    if (error.statusCode == '403' || error.statusCode == '401') {
      return 'Kamu tidak memiliki akses untuk mengunggah foto. Pastikan sudah masuk.';
    }
    if (error.statusCode == '413') {
      return 'Ukuran foto terlalu besar (maksimal 5 MB).';
    }
    return 'Gagal memproses foto. Coba lagi.';
  }

  final text = error.toString().toLowerCase();
  if (text.contains('socketexception') ||
      text.contains('failed host lookup') ||
      text.contains('clientexception') ||
      text.contains('xmlhttprequest') ||
      text.contains('network')) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internetmu.';
  }
  if (text.contains('timeout') || text.contains('timed out')) {
    return 'Permintaan terlalu lama. Coba lagi.';
  }
  return 'Terjadi kesalahan yang tidak terduga. Coba lagi.';
}
