import 'package:flutter_application_6_aas/models/vehicle.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_application_6_aas/models/vehicle_image.dart';
import 'package:flutter_application_6_aas/providers/listing_form_provider.dart';
import 'package:flutter_application_6_aas/services/storage_service.dart';
import 'package:flutter_application_6_aas/services/vehicle_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Vehicle _vehicle({List<VehicleImage> images = const <VehicleImage>[]}) {
  return Vehicle(
    id: 'vehicle-1',
    sellerId: 'user-1',
    title: 'Toyota Corolla 1983 Sedan',
    category: VehicleCategory.mobil,
    year: 1983,
    price: 125000000,
    city: 'Yogyakarta',
    cc: 1587,
    transmission: Transmission.manual,
    documentStatus: DocumentStatus.lengkapHidup,
    condition: VehicleCondition.original,
    description: 'Mesin sehat, body original, surat lengkap.',
    status: ListingStatus.tersedia,
    createdAt: DateTime(2026, 12, 20),
    updatedAt: DateTime(2026, 12, 20),
    images: images,
  );
}

void main() {
  late VehicleService service;

  setUpAll(() {
    // Service tidak memanggil jaringan pada test di bawah; client hanya
    // dibutuhkan untuk memenuhi konstruktor.
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-anon-key',
    );
    service = VehicleService(client, StorageService(client));
  });

  group('ListingFormProvider mode edit', () {
    final images = <VehicleImage>[
      const VehicleImage(
        id: 'img-b',
        vehicleId: 'vehicle-1',
        storagePath: 'user-1/vehicle-1/b.jpg',
        sortOrder: 1,
      ),
      const VehicleImage(
        id: 'img-a',
        vehicleId: 'vehicle-1',
        storagePath: 'user-1/vehicle-1/a.jpg',
        sortOrder: 0,
      ),
    ];

    test('memuat foto lama terurut dan mode edit aktif', () {
      final provider = ListingFormProvider(
        service,
        initialVehicle: _vehicle(images: images),
      );

      expect(provider.isEditMode, isTrue);
      expect(provider.initialVehicle?.id, 'vehicle-1');
      expect(provider.keptImages.map((image) => image.id), <String>[
        'img-a',
        'img-b',
      ]);
      expect(provider.totalPhotoCount, 2);
      expect(provider.newPhotos, isEmpty);
      expect(provider.validatePhotos(), isTrue);
    });

    test('menghapus foto lama mengurangi jumlah foto', () {
      final provider = ListingFormProvider(
        service,
        initialVehicle: _vehicle(images: images),
      );

      final sorted = provider.keptImages;
      provider.removeKeptImage(sorted[0]);
      expect(provider.keptImages.map((image) => image.id), <String>['img-b']);
      expect(provider.totalPhotoCount, 1);

      provider.removeKeptImage(sorted[1]);
      expect(provider.hasPhotos, isFalse);
      expect(provider.validatePhotos(), isFalse);
      expect(provider.photoError, contains('minimal 1 foto'));
    });
  });

  test('mode tambah: validasi foto kosong memberi pesan error', () {
    final provider = ListingFormProvider(service);

    expect(provider.isEditMode, isFalse);
    expect(provider.totalPhotoCount, 0);
    expect(provider.validatePhotos(), isFalse);
    expect(provider.photoError, 'Tambahkan minimal 1 foto kendaraan.');
  });
}
