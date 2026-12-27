import 'dart:typed_data';

/// Satu baris pada tabel `vehicle_images`.
/// File fisiknya ada di Supabase Storage pada [storagePath].
class VehicleImage {
  const VehicleImage({
    required this.id,
    required this.vehicleId,
    required this.storagePath,
    this.sortOrder = 0,
    this.createdAt,
  });

  final String id;
  final String vehicleId;
  final String storagePath;

  /// 0 = foto utama (sampul), 1-2 = foto tambahan.
  final int sortOrder;
  final DateTime? createdAt;

  factory VehicleImage.fromJson(Map<String, dynamic> json) {
    return VehicleImage(
      id: (json['id'] as String?) ?? '',
      vehicleId: (json['vehicle_id'] as String?) ?? '',
      storagePath: (json['storage_path'] as String?) ?? '',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? ''),
    );
  }
}

/// Foto yang sudah dibaca ke memori dan siap diunggah ke Supabase Storage.
class VehiclePhotoUpload {
  const VehiclePhotoUpload({required this.bytes, required this.contentType});

  final Uint8List bytes;

  /// Salah satu dari `image/jpeg`, `image/png`, `image/webp`.
  final String contentType;
}
