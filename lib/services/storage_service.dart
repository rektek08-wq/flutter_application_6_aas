import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Pembungkus Supabase Storage untuk bucket `vehicle-photos`.
///
/// Semua path wajib berada di folder milik user:
/// `{auth.uid()}/{vehicleId}/{timestamp}-{sequence}.{ext}` agar lolos policy RLS.
class StorageService {
  StorageService(this._client);

  final SupabaseClient _client;

  String get _bucketId => SupabaseConfig.vehiclePhotosBucket;

  /// URL publik untuk foto di bucket `vehicle-photos`.
  String publicUrl(String storagePath) {
    return _client.storage.from(_bucketId).getPublicUrl(storagePath);
  }

  /// Mengunggah satu foto dan mengembalikan `storage_path` untuk disimpan
  /// di tabel `vehicle_images`.
  Future<String> uploadVehiclePhoto({
    required String userId,
    required String vehicleId,
    required Uint8List bytes,
    required String contentType,
    required int sequence,
    DateTime? timestamp,
  }) async {
    final millis = (timestamp ?? DateTime.now()).millisecondsSinceEpoch;
    final extension = _extensionFor(contentType);
    final path = '$userId/$vehicleId/$millis-$sequence.$extension';

    await _client.storage
        .from(_bucketId)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            cacheControl: '3600',
            upsert: false,
          ),
        );
    return path;
  }

  /// Menghapus satu atau beberapa file foto (dipakai saat kompensasi gagal
  /// simpan, dan nanti saat hapus/edit iklan di Fase 2).
  Future<void> removeVehiclePhotos(List<String> storagePaths) async {
    if (storagePaths.isEmpty) return;
    await _client.storage.from(_bucketId).remove(storagePaths);
  }

  String _extensionFor(String contentType) {
    switch (contentType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }
}
