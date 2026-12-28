import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/catalog_query.dart';
import '../models/vehicle.dart';

/// Query Supabase untuk katalog dan detail kendaraan.
/// Tidak ada widget yang boleh memanggil Supabase secara langsung.
class VehicleService {
  VehicleService(this._client);

  final SupabaseClient _client;

  /// `profiles!vehicles_seller_id_fkey` wajib memakai hint FK: tanpa itu
  /// PostgREST menganggap embed ambigu (ada relasi langsung `seller_id` dan
  /// relasi many-to-many lewat `favorites`) dan membalas HTTP 300.
  static const String _selectWithRelations =
      '*, vehicle_images(*), '
      'profiles!vehicles_seller_id_fkey(id, full_name, city, whatsapp, created_at)';

  /// Katalog publik: iklan (Tersedia & Terjual) sesuai kriteria [query].
  ///
  /// Pencarian teks memakai `ilike` pada judul, kota, dan deskripsi;
  /// filter & urutan dikerjakan di server agar tetap benar walau katalog
  /// melebihi batas 100 baris.
  Future<List<Vehicle>> fetchVehicles({
    CatalogQuery query = const CatalogQuery(),
  }) async {
    var filters = _client.from('vehicles').select(_selectWithRelations);

    final keyword = query.sanitizedKeyword;
    if (keyword.isNotEmpty) {
      // `*` adalah alias wildcard `%` pada ekspresi logika PostgREST.
      filters = filters.or(
        'title.ilike.*$keyword*,'
        'city.ilike.*$keyword*,'
        'description.ilike.*$keyword*',
      );
    }
    final category = query.category;
    if (category != null) {
      filters = filters.eq('category', category.value);
    }
    final status = query.status;
    if (status != null) {
      filters = filters.eq('status', status.value);
    }
    final condition = query.condition;
    if (condition != null) {
      filters = filters.eq('condition', condition.value);
    }
    final minPrice = query.minPrice;
    if (minPrice != null) {
      filters = filters.gte('price', minPrice);
    }
    final maxPrice = query.maxPrice;
    if (maxPrice != null) {
      filters = filters.lte('price', maxPrice);
    }
    final minYear = query.minYear;
    if (minYear != null) {
      filters = filters.gte('year', minYear);
    }
    final maxYear = query.maxYear;
    if (maxYear != null) {
      filters = filters.lte('year', maxYear);
    }

    final ready = filters;
    final rows = switch (query.sort) {
      CatalogSort.terbaru =>
        await ready.order('created_at', ascending: false).limit(100),
      CatalogSort.hargaTerendah =>
        await ready
            .order('price', ascending: true)
            .order('created_at', ascending: false)
            .limit(100),
      CatalogSort.hargaTertinggi =>
        await ready
            .order('price', ascending: false)
            .order('created_at', ascending: false)
            .limit(100),
      CatalogSort.tahunTerbaru =>
        await ready
            .order('year', ascending: false)
            .order('created_at', ascending: false)
            .limit(100),
      CatalogSort.tahunTerlama =>
        await ready
            .order('year', ascending: true)
            .order('created_at', ascending: false)
            .limit(100),
    };

    return rows.map(Vehicle.fromJson).toList();
  }

  /// Detail satu kendaraan; `null` bila iklan sudah tidak ada.
  Future<Vehicle?> fetchVehicleById(String id) async {
    final row = await _client
        .from('vehicles')
        .select(_selectWithRelations)
        .eq('id', id)
        .maybeSingle();

    return row == null ? null : Vehicle.fromJson(row);
  }
}
