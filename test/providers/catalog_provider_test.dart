import 'package:flutter_application_6_aas/models/catalog_query.dart';
import 'package:flutter_application_6_aas/models/vehicle.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_application_6_aas/providers/catalog_provider.dart';
import 'package:flutter_application_6_aas/services/storage_service.dart';
import 'package:flutter_application_6_aas/services/vehicle_service.dart';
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

class _FakeVehicleService extends VehicleService {
  _FakeVehicleService()
    : super(
        SupabaseClient('https://example.supabase.co', 'test-anon-key'),
        StorageService(
          SupabaseClient('https://example.supabase.co', 'test-anon-key'),
        ),
      );

  final List<CatalogQuery> queries = <CatalogQuery>[];
  List<Vehicle> result = const <Vehicle>[];
  Object? error;

  @override
  Future<List<Vehicle>> fetchVehicles({
    CatalogQuery query = const CatalogQuery(),
  }) async {
    queries.add(query);
    final failure = error;
    if (failure != null) throw failure;
    return result;
  }
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('load memuat katalog dengan query default sekali saja', () async {
    final fake = _FakeVehicleService()..result = <Vehicle>[_vehicle()];
    final provider = CatalogProvider(fake);

    await provider.load();
    expect(provider.vehicles, hasLength(1));
    expect(provider.hasLoadedOnce, isTrue);
    expect(provider.errorMessage, isNull);
    expect(fake.queries.single, const CatalogQuery());

    await provider.load();
    expect(fake.queries, hasLength(1));
    provider.dispose();
  });

  test('setKeyword memakai debounce lalu memuat hasil', () async {
    final fake = _FakeVehicleService();
    final provider = CatalogProvider(fake);

    provider.setKeyword('corolla');
    expect(provider.query.keyword, 'corolla');
    expect(fake.queries, isEmpty);

    provider.setKeyword('corolla 1983');
    expect(fake.queries, isEmpty);

    await Future<void>.delayed(
      CatalogProvider.searchDebounce + const Duration(milliseconds: 80),
    );
    expect(fake.queries, hasLength(1));
    expect(fake.queries.single.keyword, 'corolla 1983');
    provider.dispose();
  });

  test('clearKeyword langsung memuat ulang tanpa menunggu debounce', () async {
    final fake = _FakeVehicleService();
    final provider = CatalogProvider(fake);

    provider.setKeyword('honda');
    provider.clearKeyword();
    await _flush();

    expect(fake.queries, hasLength(1));
    expect(fake.queries.single.keyword, '');
    provider.dispose();
  });

  test(
    'applyQuery mengirim filter baru; error mengosongkan daftar lama',
    () async {
      final fake = _FakeVehicleService()..result = <Vehicle>[_vehicle()];
      final provider = CatalogProvider(fake);
      await provider.load();

      fake.error = Exception('network down');
      provider.applyQuery(const CatalogQuery(category: VehicleCategory.motor));
      await _flush();

      expect(fake.queries.last.category, VehicleCategory.motor);
      expect(provider.vehicles, isEmpty);
      expect(provider.hasLoadedOnce, isTrue);
      expect(provider.isLoading, isFalse);
      expect(
        provider.errorMessage,
        contains('Tidak dapat terhubung ke server'),
      );
      provider.dispose();
    },
  );

  test('resetAll menghapus filter, kata kunci, dan urutan', () async {
    final fake = _FakeVehicleService();
    final provider = CatalogProvider(fake);

    provider.applyQuery(
      const CatalogQuery(
        keyword: 'corolla',
        category: VehicleCategory.mobil,
        status: ListingStatus.tersedia,
        minPrice: 10000000,
        sort: CatalogSort.hargaTerendah,
      ),
    );
    await _flush();
    expect(fake.queries.last.hasConstraints, isTrue);

    provider.resetAll();
    await _flush();

    expect(provider.query, const CatalogQuery());
    expect(fake.queries.last, const CatalogQuery());
    provider.dispose();
  });

  test('clearFilters mempertahankan kata kunci dan urutan', () async {
    final fake = _FakeVehicleService();
    final provider = CatalogProvider(fake);

    provider.applyQuery(
      const CatalogQuery(
        keyword: 'corolla',
        category: VehicleCategory.mobil,
        sort: CatalogSort.tahunTerbaru,
      ),
    );
    await _flush();

    provider.clearFilters();
    await _flush();

    expect(fake.queries.last.keyword, 'corolla');
    expect(fake.queries.last.sort, CatalogSort.tahunTerbaru);
    expect(fake.queries.last.activeFilterCount, 0);
    provider.dispose();
  });
}
