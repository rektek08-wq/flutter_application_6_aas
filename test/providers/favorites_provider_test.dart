import 'dart:async';

import 'package:flutter_application_6_aas/models/vehicle.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_application_6_aas/providers/favorites_provider.dart';
import 'package:flutter_application_6_aas/services/favorite_service.dart';
import 'package:flutter_application_6_aas/utils/error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Vehicle _vehicle({String id = 'v1', String title = 'Toyota Corolla 1983'}) {
  return Vehicle(
    id: id,
    sellerId: 'u1',
    title: title,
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
  );
}

class _FakeFavoriteService extends FavoriteService {
  _FakeFavoriteService()
    : super(SupabaseClient('https://example.supabase.co', 'test-anon-key'));

  final List<String> fetchedFor = <String>[];
  final List<String> added = <String>[];
  final List<String> removed = <String>[];
  Map<String, List<Vehicle>> vehiclesByUser = <String, List<Vehicle>>{};
  Object? fetchError;
  Object? addError;
  Object? removeError;
  Completer<void>? fetchGate;

  @override
  Future<List<Vehicle>> fetchFavoriteVehicles(String userId) async {
    fetchedFor.add(userId);
    final gate = fetchGate;
    if (gate != null) await gate.future;
    final failure = fetchError;
    if (failure != null) throw failure;
    return vehiclesByUser[userId] ?? const <Vehicle>[];
  }

  @override
  Future<void> addFavorite({
    required String userId,
    required String vehicleId,
  }) async {
    final failure = addError;
    if (failure != null) throw failure;
    added.add(vehicleId);
  }

  @override
  Future<void> removeFavorite({
    required String userId,
    required String vehicleId,
  }) async {
    final failure = removeError;
    if (failure != null) throw failure;
    removed.add(vehicleId);
  }
}

void main() {
  test('load memuat favorit pengguna dan menandai id-nya', () async {
    final vehicle = _vehicle();
    final fake = _FakeFavoriteService()
      ..vehiclesByUser = <String, List<Vehicle>>{
        'u1': <Vehicle>[vehicle],
      };
    final provider = FavoritesProvider(fake);

    await provider.load(userId: 'u1');

    expect(provider.vehicles, hasLength(1));
    expect(provider.count, 1);
    expect(provider.isFavorite('v1'), isTrue);
    expect(provider.isFavorite('v2'), isFalse);
    expect(provider.hasLoadedOnce, isTrue);
    expect(fake.fetchedFor, <String>['u1']);

    // Tanpa force, load tidak memanggil server lagi.
    await provider.load(userId: 'u1');
    expect(fake.fetchedFor, hasLength(1));
  });

  test('toggle menambah lalu menghapus favorit secara optimistis', () async {
    final vehicle = _vehicle();
    final fake = _FakeFavoriteService();
    final provider = FavoritesProvider(fake);
    await provider.load(userId: 'u1');

    final addError = await provider.toggle(vehicle);
    expect(addError, isNull);
    expect(fake.added, <String>['v1']);
    expect(provider.isFavorite('v1'), isTrue);
    expect(provider.vehicles.map((item) => item.id), <String>['v1']);

    final removeError = await provider.toggle(vehicle);
    expect(removeError, isNull);
    expect(fake.removed, <String>['v1']);
    expect(provider.isFavorite('v1'), isFalse);
    expect(provider.vehicles, isEmpty);
    expect(provider.isBusy('v1'), isFalse);
  });

  test('toggle mengembalikan pesan error dan status hati semula', () async {
    final vehicle = _vehicle();
    final fake = _FakeFavoriteService()
      ..addError = const AppException('Koneksi terputus.');
    final provider = FavoritesProvider(fake);
    await provider.load(userId: 'u1');

    final error = await provider.toggle(vehicle);
    expect(error, 'Koneksi terputus.');
    expect(provider.isFavorite('v1'), isFalse);
    expect(provider.vehicles, isEmpty);
  });

  test('gagal menghapus mengembalikan hati menjadi terisi', () async {
    final vehicle = _vehicle();
    final fake = _FakeFavoriteService()
      ..vehiclesByUser = <String, List<Vehicle>>{
        'u1': <Vehicle>[vehicle],
      }
      ..removeError = Exception('network');
    final provider = FavoritesProvider(fake);
    await provider.load(userId: 'u1');

    final error = await provider.toggle(vehicle);
    expect(error, contains('Tidak dapat terhubung ke server'));
    expect(provider.isFavorite('v1'), isTrue);
    expect(provider.vehicles, hasLength(1));
  });

  test('toggle tanpa sesi mengembalikan pesan', () async {
    final provider = FavoritesProvider(_FakeFavoriteService());
    final error = await provider.toggle(_vehicle());
    expect(error, contains('Sesi kamu sudah berakhir'));
  });

  test('berganti pengguna membuang data pengguna sebelumnya', () async {
    final vehicle = _vehicle();
    final fake = _FakeFavoriteService()
      ..vehiclesByUser = <String, List<Vehicle>>{
        'u1': <Vehicle>[vehicle],
        'u2': const <Vehicle>[],
      };
    final provider = FavoritesProvider(fake);

    await provider.load(userId: 'u1');
    expect(provider.count, 1);

    await provider.load(userId: 'u2');
    expect(provider.vehicles, isEmpty);
    expect(provider.isFavorite('v1'), isFalse);
    expect(provider.count, 0);
    expect(fake.fetchedFor, <String>['u1', 'u2']);
  });

  test('error saat memuat disimpan sebagai pesan yang ramah', () async {
    final fake = _FakeFavoriteService()..fetchError = Exception('network');
    final provider = FavoritesProvider(fake);

    await provider.load(userId: 'u1');
    expect(provider.errorMessage, contains('Tidak dapat terhubung ke server'));
    expect(provider.hasLoadedOnce, isFalse);
  });

  test(
    'load menunggu permintaan yang masih berjalan untuk pengguna sama',
    () async {
      final vehicle = _vehicle();
      final fake = _FakeFavoriteService()
        ..vehiclesByUser = <String, List<Vehicle>>{
          'u1': <Vehicle>[vehicle],
        }
        ..fetchGate = Completer<void>();
      final provider = FavoritesProvider(fake);

      final first = provider.load(userId: 'u1');
      final second = provider.load(userId: 'u1');
      expect(provider.isLoading, isTrue);
      expect(fake.fetchedFor, <String>['u1']);

      fake.fetchGate!.complete();
      await Future.wait(<Future<void>>[first, second]);

      expect(provider.isLoading, isFalse);
      expect(provider.isFavorite('v1'), isTrue);
      expect(fake.fetchedFor, <String>['u1']);
    },
  );

  test('clear mengosongkan seluruh state', () async {
    final fake = _FakeFavoriteService()
      ..vehiclesByUser = <String, List<Vehicle>>{
        'u1': <Vehicle>[_vehicle()],
      };
    final provider = FavoritesProvider(fake);
    await provider.load(userId: 'u1');

    provider.clear();
    expect(provider.vehicles, isEmpty);
    expect(provider.userId, isNull);
    expect(provider.count, 0);
    expect(provider.hasLoadedOnce, isFalse);
    expect(provider.errorMessage, isNull);
  });
}
