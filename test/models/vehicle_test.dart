import 'package:flutter_application_6_aas/models/vehicle.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _sampleJson() => <String, dynamic>{
  'id': 'vehicle-1',
  'seller_id': 'user-1',
  'title': 'Toyota Corolla 1983 Sedan',
  'category': 'mobil',
  'year': 1983,
  'price': 125000000,
  'city': 'Yogyakarta',
  'cc': 1587,
  'transmission': 'manual',
  'document_status': 'lengkap_hidup',
  'condition': 'original',
  'description': 'Mesin sehat, body original, surat lengkap.',
  'status': 'tersedia',
  'created_at': '2026-12-20T08:00:00Z',
  'updated_at': '2026-12-20T08:00:00Z',
  'vehicle_images': <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'img-2',
      'vehicle_id': 'vehicle-1',
      'storage_path': 'user-1/vehicle-1/2.jpg',
      'sort_order': 1,
      'created_at': '2026-12-20T08:00:02Z',
    },
    <String, dynamic>{
      'id': 'img-1',
      'vehicle_id': 'vehicle-1',
      'storage_path': 'user-1/vehicle-1/1.jpg',
      'sort_order': 0,
      'created_at': '2026-12-20T08:00:01Z',
    },
  ],
  'profiles': <String, dynamic>{
    'id': 'user-1',
    'full_name': 'Budi Santoso',
    'city': 'Yogyakarta',
    'whatsapp': '6281234567890',
    'created_at': '2026-01-01T00:00:00Z',
  },
};

void main() {
  group('Vehicle.fromJson', () {
    test('membaca kolom, relasi, dan enum dengan benar', () {
      final vehicle = Vehicle.fromJson(_sampleJson());

      expect(vehicle.id, 'vehicle-1');
      expect(vehicle.sellerId, 'user-1');
      expect(vehicle.title, 'Toyota Corolla 1983 Sedan');
      expect(vehicle.category, VehicleCategory.mobil);
      expect(vehicle.year, 1983);
      expect(vehicle.price, 125000000);
      expect(vehicle.city, 'Yogyakarta');
      expect(vehicle.cc, 1587);
      expect(vehicle.transmission, Transmission.manual);
      expect(vehicle.documentStatus, DocumentStatus.lengkapHidup);
      expect(vehicle.condition, VehicleCondition.original);
      expect(vehicle.status, ListingStatus.tersedia);
      expect(vehicle.images, hasLength(2));
      expect(vehicle.seller?.fullName, 'Budi Santoso');
      expect(vehicle.seller?.whatsapp, '6281234567890');
    });

    test('mengurutkan foto dan memilih sampul (sort_order terkecil)', () {
      final vehicle = Vehicle.fromJson(_sampleJson());

      expect(vehicle.sortedImages.first.id, 'img-1');
      expect(vehicle.coverImage?.storagePath, 'user-1/vehicle-1/1.jpg');
    });

    test('tahan terhadap enum asing dan relasi kosong', () {
      final json = _sampleJson()
        ..['category'] = 'truk'
        ..['transmission'] = 'cvt'
        ..['document_status'] = 'lainnya'
        ..['condition'] = 'rusak'
        ..['status'] = 'draft'
        ..remove('vehicle_images')
        ..remove('profiles');

      final vehicle = Vehicle.fromJson(json);
      expect(vehicle.category, VehicleCategory.mobil);
      expect(vehicle.transmission, Transmission.manual);
      expect(vehicle.documentStatus, DocumentStatus.lengkapHidup);
      expect(vehicle.condition, VehicleCondition.original);
      expect(vehicle.status, ListingStatus.tersedia);
      expect(vehicle.images, isEmpty);
      expect(vehicle.coverImage, isNull);
      expect(vehicle.seller, isNull);
    });

    test('isOwnedBy hanya true untuk pemilik', () {
      final vehicle = Vehicle.fromJson(_sampleJson());
      expect(vehicle.isOwnedBy('user-1'), isTrue);
      expect(vehicle.isOwnedBy('user-2'), isFalse);
      expect(vehicle.isOwnedBy(null), isFalse);
    });
  });

  group('VehicleDraft', () {
    test('toInsertJson memetakan enum ke nilai DB dan memangkas spasi', () {
      const draft = VehicleDraft(
        title: '  Honda CB 1978  ',
        category: VehicleCategory.motor,
        year: 1978,
        price: 45000000,
        city: ' Bandung ',
        cc: 750,
        transmission: Transmission.otomatis,
        documentStatus: DocumentStatus.suratSebelah,
        condition: VehicleCondition.restorasi,
        description: '  Restorasi rapi, mesin sehat.  ',
      );

      final json = draft.toInsertJson('user-9');
      expect(json['seller_id'], 'user-9');
      expect(json['title'], 'Honda CB 1978');
      expect(json['category'], 'motor');
      expect(json['city'], 'Bandung');
      expect(json['transmission'], 'otomatis');
      expect(json['document_status'], 'surat_sebelah');
      expect(json['condition'], 'restorasi');
      expect(json['description'], 'Restorasi rapi, mesin sehat.');
      expect(json['status'], 'tersedia');
    });

    test('toUpdateJson tidak menyertakan seller_id dan status', () {
      const draft = VehicleDraft(
        title: '  Toyota Corolla 1983  ',
        category: VehicleCategory.mobil,
        year: 1983,
        price: 125000000,
        city: 'Yogyakarta',
        cc: 1587,
        transmission: Transmission.manual,
        documentStatus: DocumentStatus.lengkapHidup,
        condition: VehicleCondition.original,
        description: 'Mesin sehat, body original, surat lengkap.',
        status: ListingStatus.terjual,
      );

      final json = draft.toUpdateJson();
      expect(json['title'], 'Toyota Corolla 1983');
      expect(json.containsKey('seller_id'), isFalse);
      expect(json.containsKey('status'), isFalse);
    });
  });

  test('Vehicle.copyWith mengganti status tanpa mengubah kolom lain', () {
    final vehicle = Vehicle.fromJson(_sampleJson());
    final sold = vehicle.copyWith(status: ListingStatus.terjual);

    expect(sold.status, ListingStatus.terjual);
    expect(sold.id, vehicle.id);
    expect(sold.title, vehicle.title);
    expect(sold.price, vehicle.price);
    expect(sold.images, same(vehicle.images));
    expect(sold.seller, same(vehicle.seller));
  });

  test('label enum berbahasa Indonesia', () {
    expect(VehicleCategory.mobil.label, 'Mobil Klasik');
    expect(DocumentStatus.lengkapPajakMati.label, 'Lengkap Pajak Mati');
    expect(VehicleCondition.bahan.label, 'Bahan');
    expect(ListingStatus.terjual.label, 'Terjual');
  });
}
