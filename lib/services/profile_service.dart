import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

/// Semua query Supabase untuk tabel `profiles` milik pengguna yang masuk.
/// Tidak ada widget yang boleh memanggil Supabase secara langsung.
class ProfileService {
  ProfileService(this._client);

  final SupabaseClient _client;

  static const String _columns = 'id, full_name, city, whatsapp, created_at';

  /// Mengambil profil milik [userId]; `null` bila baris belum ada.
  Future<Profile?> fetchProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select(_columns)
        .eq('id', userId)
        .maybeSingle();

    return row == null ? null : Profile.fromJson(row);
  }

  /// Membuat atau memperbarui profil milik pengguna. `upsert` dipakai agar
  /// tetap berhasil bila baris profil belum sempat dibuat oleh trigger.
  Future<Profile> saveProfile({
    required String userId,
    required String fullName,
    required String city,
    required String whatsapp,
  }) async {
    final row = await _client
        .from('profiles')
        .upsert(<String, dynamic>{
          'id': userId,
          'full_name': fullName.trim(),
          'city': city.trim(),
          'whatsapp': whatsapp,
        }, onConflict: 'id')
        .select(_columns)
        .single();

    return Profile.fromJson(row);
  }
}
