import 'profile.dart';
import 'vehicle_enums.dart';
import 'vehicle_image.dart';

/// Data iklan kendaraan (tabel `vehicles`) beserta relasi foto & penjual.
class Vehicle {
  const Vehicle({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.category,
    required this.year,
    required this.price,
    required this.city,
    required this.cc,
    required this.transmission,
    required this.documentStatus,
    required this.condition,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.images = const <VehicleImage>[],
    this.seller,
  });

  final String id;
  final String sellerId;
  final String title;
  final VehicleCategory category;
  final int year;

  /// Harga dalam Rupiah (tanpa desimal).
  final int price;
  final String city;
  final int cc;
  final Transmission transmission;
  final DocumentStatus documentStatus;
  final VehicleCondition condition;
  final String description;
  final ListingStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Relasi `vehicle_images` (belum tentu terurut).
  final List<VehicleImage> images;

  /// Relasi `profiles` milik penjual (bisa null bila embed gagal).
  final Profile? seller;

  /// Foto terurut berdasarkan [VehicleImage.sortOrder]; elemen pertama = sampul.
  List<VehicleImage> get sortedImages {
    final sorted = List<VehicleImage>.of(images);
    sorted.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return sorted;
  }

  VehicleImage? get coverImage {
    final sorted = sortedImages;
    return sorted.isEmpty ? null : sorted.first;
  }

  bool isOwnedBy(String? userId) => userId != null && userId == sellerId;

  /// Salinan dengan status yang diperbarui (dipakai untuk update optimistis
  /// di daftar "Iklan Saya").
  Vehicle copyWith({ListingStatus? status}) {
    return Vehicle(
      id: id,
      sellerId: sellerId,
      title: title,
      category: category,
      year: year,
      price: price,
      city: city,
      cc: cc,
      transmission: transmission,
      documentStatus: documentStatus,
      condition: condition,
      description: description,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      images: images,
      seller: seller,
    );
  }

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final rawImages = json['vehicle_images'];
    final images = rawImages is List
        ? rawImages
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) =>
                    VehicleImage.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <VehicleImage>[];

    final rawSeller = json['profiles'];
    final seller = rawSeller is Map<Object?, Object?>
        ? Profile.fromJson(Map<String, dynamic>.from(rawSeller))
        : null;

    return Vehicle(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      title: (json['title'] as String?) ?? '',
      category: VehicleCategory.fromValue(json['category']),
      year: (json['year'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toInt() ?? 0,
      city: (json['city'] as String?) ?? '',
      cc: (json['cc'] as num?)?.toInt() ?? 0,
      transmission: Transmission.fromValue(json['transmission']),
      documentStatus: DocumentStatus.fromValue(json['document_status']),
      condition: VehicleCondition.fromValue(json['condition']),
      description: (json['description'] as String?) ?? '',
      status: ListingStatus.fromValue(json['status']),
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse((json['updated_at'] as String?) ?? '')?.toLocal() ??
          DateTime.now(),
      images: images,
      seller: seller,
    );
  }
}

/// Data isian form iklan yang siap dikirim ke tabel `vehicles`.
class VehicleDraft {
  const VehicleDraft({
    required this.title,
    required this.category,
    required this.year,
    required this.price,
    required this.city,
    required this.cc,
    required this.transmission,
    required this.documentStatus,
    required this.condition,
    required this.description,
    this.status = ListingStatus.tersedia,
  });

  final String title;
  final VehicleCategory category;
  final int year;
  final int price;
  final String city;
  final int cc;
  final Transmission transmission;
  final DocumentStatus documentStatus;
  final VehicleCondition condition;
  final String description;
  final ListingStatus status;

  /// Kolom isi iklan yang boleh diubah pemilik. `seller_id` dan `status`
  /// tidak termasuk: status diubah lewat aksi "Tandai Terjual/Tersedia".
  Map<String, dynamic> _contentJson() {
    return <String, dynamic>{
      'title': title.trim(),
      'category': category.value,
      'year': year,
      'price': price,
      'city': city.trim(),
      'cc': cc,
      'transmission': transmission.value,
      'document_status': documentStatus.value,
      'condition': condition.value,
      'description': description.trim(),
    };
  }

  Map<String, dynamic> toInsertJson(String sellerId) {
    return <String, dynamic>{
      'seller_id': sellerId,
      ..._contentJson(),
      'status': status.value,
    };
  }

  Map<String, dynamic> toUpdateJson() => _contentJson();
}
