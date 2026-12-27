import 'phone_utils.dart';

/// Validator form yang pesannya ramah pengguna (bahasa Indonesia).
class Validators {
  const Validators._();

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email wajib diisi.';
    if (!_emailRegex.hasMatch(v)) return 'Format email tidak valid.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password wajib diisi.';
    if (v.length < 8) return 'Password minimal 8 karakter.';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final v = value ?? '';
    if (v.isEmpty) return 'Konfirmasi password wajib diisi.';
    if (v != original) return 'Konfirmasi password tidak sama.';
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nama lengkap wajib diisi.';
    if (v.length < 3) return 'Nama lengkap minimal 3 karakter.';
    if (v.length > 80) return 'Nama lengkap maksimal 80 karakter.';
    return null;
  }

  static String? city(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Kota wajib diisi.';
    if (v.length < 2) return 'Nama kota minimal 2 karakter.';
    if (v.length > 60) return 'Nama kota maksimal 60 karakter.';
    return null;
  }

  static String? whatsapp(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nomor WhatsApp wajib diisi.';
    if (normalizeWhatsAppNumber(v) == null) {
      return 'Nomor WhatsApp tidak valid. Gunakan format 08xx atau 628xx.';
    }
    return null;
  }

  static String? title(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Judul iklan wajib diisi.';
    if (v.length < 5) return 'Judul minimal 5 karakter.';
    if (v.length > 100) return 'Judul maksimal 100 karakter.';
    return null;
  }

  static String? year(String? value, {DateTime? now}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Tahun wajib diisi.';
    final parsed = int.tryParse(v);
    if (parsed == null) return 'Tahun harus berupa angka.';
    final maxYear = (now ?? DateTime.now()).year;
    if (parsed < 1900 || parsed > maxYear) {
      return 'Tahun harus antara 1900 dan $maxYear.';
    }
    return null;
  }

  static String? price(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Harga wajib diisi.';
    final parsed = int.tryParse(v);
    if (parsed == null) return 'Harga harus berupa angka.';
    if (parsed <= 0) return 'Harga harus lebih dari 0.';
    if (parsed > 999999999999) return 'Harga terlalu besar.';
    return null;
  }

  static String? engineCapacity(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Kapasitas mesin (cc) wajib diisi.';
    final parsed = int.tryParse(v);
    if (parsed == null) return 'CC harus berupa angka.';
    if (parsed < 50 || parsed > 20000) {
      return 'CC harus antara 50 dan 20.000.';
    }
    return null;
  }

  static String? description(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Deskripsi wajib diisi.';
    if (v.length < 20) return 'Deskripsi minimal 20 karakter.';
    if (v.length > 2000) return 'Deskripsi maksimal 2.000 karakter.';
    return null;
  }
}
