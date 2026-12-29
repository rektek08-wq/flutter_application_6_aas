import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/vehicle.dart';

/// Semua query Supabase untuk tabel `favorites`.
class FavoriteService {
  FavoriteService(this._client);

  final SupabaseClient _client;

  /// Relasi kendaraan yang sama dengan katalog (foto + profil penjual).
  static const String _vehicleRelations =
      '*, vehicle_images(*), '
      'profiles!vehicles_seller_id_fkey(id, full_name, city, whatsapp, created_at)';

  /// Kendaraan favorit milik [userId], yang terakhir disimpan lebih dulu.
  Future<List<Vehicle>> fetchFavoriteVehicles(String userId) async {
    final rows = await _client
        .from('favorites')
        .select('vehicle_id, vehicles($_vehicleRelations)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    final vehicles = <Vehicle>[];
    for (final row in rows) {
      final rawVehicle = row['vehicles'];
      if (rawVehicle is Map<Object?, Object?>) {
        vehicles.add(Vehicle.fromJson(Map<String, dynamic>.from(rawVehicle)));
      }
    }
    return vehicles;
  }

  /// Menyimpan kendaraan ke favorit. Bila sudah tersimpan, tidak error.
  Future<void> addFavorite({
    required String userId,
    required String vehicleId,
  }) async {
    await _client
        .from('favorites')
        .upsert(
          <String, dynamic>{'user_id': userId, 'vehicle_id': vehicleId},
          onConflict: 'user_id,vehicle_id',
          ignoreDuplicates: true,
        );
  }

  /// Menghapus kendaraan dari favorit (aman bila memang belum tersimpan).
  Future<void> removeFavorite({
    required String userId,
    required String vehicleId,
  }) async {
    await _client
        .from('favorites')
        .delete()
        .eq('user_id', userId)
        .eq('vehicle_id', vehicleId);
  }
}
