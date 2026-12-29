import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/catalog_query.dart';
import '../models/vehicle.dart';
import '../models/vehicle_enums.dart';
import '../models/vehicle_image.dart';
import '../utils/error_mapper.dart';
import 'storage_service.dart';

/// Semua query Supabase untuk tabel `vehicles` dan `vehicle_images`.
/// Tidak ada widget yang boleh memanggil Supabase secara langsung.
class VehicleService {
  VehicleService(this._client, this._storage);

  final SupabaseClient _client;
  final StorageService _storage;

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

  /// Membuat iklan baru: insert `vehicles` -> upload foto -> insert
  /// `vehicle_images`. Bila salah satu langkah gagal, perubahan sebelumnya
  /// dibersihkan (compensating action) agar tidak ada data/file yatim.
  Future<Vehicle> createVehicle({
    required String sellerId,
    required VehicleDraft draft,
    required List<VehiclePhotoUpload> photos,
  }) async {
    if (photos.isEmpty) {
      throw const AppException('Minimal 1 foto kendaraan.');
    }
    if (photos.length > SupabaseConfig.maxPhotosPerVehicle) {
      throw const AppException('Maksimal 3 foto per kendaraan.');
    }

    final inserted = await _client
        .from('vehicles')
        .insert(draft.toInsertJson(sellerId))
        .select('id')
        .single();
    final vehicleId = inserted['id'] as String;

    final uploadedPaths = <String>[];
    try {
      final imageRows = <Map<String, dynamic>>[];
      for (var i = 0; i < photos.length; i++) {
        final path = await _storage.uploadVehiclePhoto(
          userId: sellerId,
          vehicleId: vehicleId,
          bytes: photos[i].bytes,
          contentType: photos[i].contentType,
          sequence: i,
        );
        uploadedPaths.add(path);
        imageRows.add(<String, dynamic>{
          'vehicle_id': vehicleId,
          'storage_path': path,
          'sort_order': i,
        });
      }

      await _client.from('vehicle_images').insert(imageRows);

      final created = await fetchVehicleById(vehicleId);
      if (created == null) {
        throw const AppException('Iklan tersimpan, tetapi gagal dimuat ulang.');
      }
      return created;
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _storage.removeVehiclePhotos(uploadedPaths);
        } catch (_) {
          // Abaikan: file yatim bisa dibersihkan manual dari dashboard Storage.
        }
      }
      try {
        await _client.from('vehicles').delete().eq('id', vehicleId);
      } catch (_) {
        // Abaikan: error asli tetap dilempar ulang ke pemanggil.
      }
      rethrow;
    }
  }

  /// Semua iklan milik [sellerId] untuk tab "Iklan Saya", terbaru lebih dulu.
  Future<List<Vehicle>> fetchMyVehicles(String sellerId) async {
    final rows = await _client
        .from('vehicles')
        .select(_selectWithRelations)
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false);

    return rows.map(Vehicle.fromJson).toList();
  }

  /// Mengubah status iklan menjadi "Tersedia" atau "Terjual".
  Future<void> setListingStatus({
    required String vehicleId,
    required ListingStatus status,
  }) async {
    final rows = await _client
        .from('vehicles')
        .update(<String, dynamic>{'status': status.value})
        .eq('id', vehicleId)
        .select('id');

    if (rows.isEmpty) {
      throw const AppException('Iklan tidak ditemukan atau bukan milikmu.');
    }
  }

  /// Mengubah isi iklan beserta fotonya.
  ///
  /// [keptImages] adalah foto lama yang dipertahankan (urutannya dirapikan
  /// ulang menjadi 0..n-1), [removedImages] foto lama yang dihapus, dan
  /// [newPhotos] foto baru yang diunggah setelah foto lama. Minimal harus ada
  /// 1 foto tersisa. Bila upload/gagal simpan, file baru dibersihkan lagi.
  Future<Vehicle> updateVehicle({
    required String vehicleId,
    required String sellerId,
    required VehicleDraft draft,
    required List<VehicleImage> keptImages,
    required List<VehicleImage> removedImages,
    required List<VehiclePhotoUpload> newPhotos,
  }) async {
    final totalPhotos = keptImages.length + newPhotos.length;
    if (totalPhotos == 0) {
      throw const AppException('Minimal 1 foto kendaraan.');
    }
    if (totalPhotos > SupabaseConfig.maxPhotosPerVehicle) {
      throw const AppException('Maksimal 3 foto per kendaraan.');
    }

    // 1) Update kolom teks lebih dulu; RLS memastikan hanya pemilik yang bisa.
    final updated = await _client
        .from('vehicles')
        .update(draft.toUpdateJson())
        .eq('id', vehicleId)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw const AppException('Iklan tidak ditemukan atau bukan milikmu.');
    }

    // 2) Unggah foto baru, lalu sinkronkan baris vehicle_images.
    final uploadedPaths = <String>[];
    try {
      final newImageRows = <Map<String, dynamic>>[];
      for (var i = 0; i < newPhotos.length; i++) {
        final sortOrder = keptImages.length + i;
        final path = await _storage.uploadVehiclePhoto(
          userId: sellerId,
          vehicleId: vehicleId,
          bytes: newPhotos[i].bytes,
          contentType: newPhotos[i].contentType,
          sequence: sortOrder,
        );
        uploadedPaths.add(path);
        newImageRows.add(<String, dynamic>{
          'vehicle_id': vehicleId,
          'storage_path': path,
          'sort_order': sortOrder,
        });
      }

      // Hapus baris lama lebih dulu: trigger batas 3 foto menghitung baris
      // yang ada saat insert, jadi slot harus sudah kosong sebelum foto baru
      // dimasukkan (mis. mengganti 1 foto saat total sudah 3).
      if (removedImages.isNotEmpty) {
        await _client
            .from('vehicle_images')
            .delete()
            .inFilter('id', removedImages.map((image) => image.id).toList());
      }

      for (var i = 0; i < keptImages.length; i++) {
        if (keptImages[i].sortOrder != i) {
          await _client
              .from('vehicle_images')
              .update(<String, dynamic>{'sort_order': i})
              .eq('id', keptImages[i].id);
        }
      }

      if (newImageRows.isNotEmpty) {
        await _client.from('vehicle_images').insert(newImageRows);
      }
    } catch (_) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _storage.removeVehiclePhotos(uploadedPaths);
        } catch (_) {
          // Abaikan: file yatim bisa dibersihkan manual dari dashboard Storage.
        }
      }
      rethrow;
    }

    // 3) File foto lama yang dihapus dibersihkan setelah DB konsisten.
    final removedPaths = removedImages
        .map((image) => image.storagePath)
        .where((path) => path.isNotEmpty)
        .toList();
    if (removedPaths.isNotEmpty) {
      try {
        await _storage.removeVehiclePhotos(removedPaths);
      } catch (_) {
        // Abaikan: baris DB sudah terhapus; file yatim bisa dibersihkan manual.
      }
    }

    final result = await fetchVehicleById(vehicleId);
    if (result == null) {
      throw const AppException('Iklan tersimpan, tetapi gagal dimuat ulang.');
    }
    return result;
  }

  /// Menghapus iklan milik sendiri beserta file fotonya di Storage.
  ///
  /// Baris `vehicle_images` dan `favorites` ikut terhapus lewat ON DELETE
  /// CASCADE. Penghapusan baris `vehicles` dilakukan lebih dulu agar bila RLS
  /// menolak (bukan pemilik), file foto tidak ikut terhapus.
  Future<void> deleteVehicle(String vehicleId) async {
    final row = await _client
        .from('vehicles')
        .select('id, vehicle_images(storage_path)')
        .eq('id', vehicleId)
        .maybeSingle();
    if (row == null) {
      throw const AppException('Iklan tidak ditemukan atau sudah dihapus.');
    }

    final rawImages = row['vehicle_images'];
    final storagePaths = rawImages is List
        ? rawImages
              .whereType<Map<Object?, Object?>>()
              .map((item) => (item['storage_path'] as String?) ?? '')
              .where((path) => path.isNotEmpty)
              .toList()
        : <String>[];

    final deleted = await _client
        .from('vehicles')
        .delete()
        .eq('id', vehicleId)
        .select('id');
    if (deleted.isEmpty) {
      throw const AppException('Kamu tidak dapat menghapus iklan ini.');
    }

    if (storagePaths.isNotEmpty) {
      try {
        await _storage.removeVehiclePhotos(storagePaths);
      } catch (_) {
        // Abaikan: iklan sudah terhapus; file yatim bisa dibersihkan manual.
      }
    }
  }
}
