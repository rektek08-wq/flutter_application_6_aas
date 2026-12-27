/// Konfigurasi Supabase yang diisi saat compile-time melalui:
///
/// ```
/// flutter run --dart-define-from-file=env.json
/// ```
///
/// Hanya URL dan publishable key (client-safe) yang boleh ada di sini.
/// Jangan pernah menaruh `service_role` / secret key di aplikasi Flutter.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static const String vehiclePhotosBucket = 'vehicle-photos';

  /// Batas foto per kendaraan (sama dengan trigger di database).
  static const int maxPhotosPerVehicle = 3;

  /// Batas ukuran satu foto (5 MB, sama dengan limit bucket).
  static const int maxPhotoBytes = 5 * 1024 * 1024;

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
