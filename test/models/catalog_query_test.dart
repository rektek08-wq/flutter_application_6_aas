import 'package:flutter_application_6_aas/models/catalog_query.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CatalogQuery', () {
    test('default: terbaru, tanpa filter, tanpa kata kunci', () {
      const query = CatalogQuery();

      expect(query.sort, CatalogSort.terbaru);
      expect(query.activeFilterCount, 0);
      expect(query.hasConstraints, isFalse);
      expect(query.hasKeyword, isFalse);
      expect(query.sanitizedKeyword, '');
      expect(query.priceRangeLabel, '');
      expect(query.yearRangeLabel, '');
    });

    test(
      'sanitizedKeyword membuang karakter yang merusak filter PostgREST',
      () {
        const query = CatalogQuery(keyword: '  Toyota, Corolla (1983)!  ');
        expect(query.sanitizedKeyword, 'Toyota Corolla 1983');
        expect(query.hasKeyword, isTrue);

        const punctuationOnly = CatalogQuery(keyword: ',,()%*');
        expect(punctuationOnly.sanitizedKeyword, '');
        expect(punctuationOnly.hasKeyword, isFalse);
        expect(punctuationOnly.hasConstraints, isFalse);
      },
    );

    test('copyWith menyetel dan menghapus filter nullable', () {
      const initial = CatalogQuery(keyword: 'corolla');
      final filtered = initial.copyWith(
        category: VehicleCategory.motor,
        status: ListingStatus.terjual,
        condition: VehicleCondition.restorasi,
        minPrice: 50000000,
        maxPrice: 150000000,
        minYear: 1970,
        maxYear: 1995,
        sort: CatalogSort.hargaTerendah,
      );

      expect(filtered.keyword, 'corolla');
      expect(filtered.category, VehicleCategory.motor);
      expect(filtered.status, ListingStatus.terjual);
      expect(filtered.condition, VehicleCondition.restorasi);
      expect(filtered.minPrice, 50000000);
      expect(filtered.maxPrice, 150000000);
      expect(filtered.minYear, 1970);
      expect(filtered.maxYear, 1995);
      expect(filtered.sort, CatalogSort.hargaTerendah);
      expect(filtered.activeFilterCount, 5);

      final cleared = filtered.copyWith(
        category: null,
        status: null,
        condition: null,
        minPrice: null,
        maxPrice: null,
        minYear: null,
        maxYear: null,
      );

      expect(cleared.keyword, 'corolla');
      expect(cleared.category, isNull);
      expect(cleared.status, isNull);
      expect(cleared.condition, isNull);
      expect(cleared.minPrice, isNull);
      expect(cleared.maxPrice, isNull);
      expect(cleared.minYear, isNull);
      expect(cleared.maxYear, isNull);
      expect(cleared.sort, CatalogSort.hargaTerendah);
      expect(cleared.activeFilterCount, 0);
    });

    test('rentang harga & tahun dihitung satu kelompok filter', () {
      const priceOnly = CatalogQuery(minPrice: 100000000);
      expect(priceOnly.activeFilterCount, 1);
      expect(priceOnly.priceRangeLabel, 'Harga ≥ Rp 100.000.000');

      const maxOnly = CatalogQuery(maxPrice: 200000000);
      expect(maxOnly.activeFilterCount, 1);
      expect(maxOnly.priceRangeLabel, 'Harga ≤ Rp 200.000.000');

      const priceRange = CatalogQuery(minPrice: 50000000, maxPrice: 150000000);
      expect(priceRange.activeFilterCount, 1);
      expect(
        priceRange.priceRangeLabel,
        'Harga Rp 50.000.000 – Rp 150.000.000',
      );

      const yearRange = CatalogQuery(minYear: 1970, maxYear: 1995);
      expect(yearRange.activeFilterCount, 1);
      expect(yearRange.yearRangeLabel, 'Tahun 1970–1995');

      const minYear = CatalogQuery(minYear: 1980);
      expect(minYear.yearRangeLabel, 'Tahun ≥ 1980');

      const maxYear = CatalogQuery(maxYear: 1990);
      expect(maxYear.yearRangeLabel, 'Tahun ≤ 1990');
    });

    test('withoutFilters mempertahankan kata kunci & urutan', () {
      const query = CatalogQuery(
        keyword: 'honda',
        category: VehicleCategory.motor,
        status: ListingStatus.tersedia,
        minPrice: 10000000,
        sort: CatalogSort.tahunTerbaru,
      );

      final cleared = query.withoutFilters();
      expect(cleared.keyword, 'honda');
      expect(cleared.sort, CatalogSort.tahunTerbaru);
      expect(cleared.activeFilterCount, 0);
      expect(cleared.hasConstraints, isTrue);
    });

    test('kesetaraan nilai dipakai untuk menghindari fetch ulang', () {
      const a = CatalogQuery(keyword: 'corolla', sort: CatalogSort.terbaru);
      const b = CatalogQuery(keyword: 'corolla');
      const c = CatalogQuery(
        keyword: 'corolla',
        sort: CatalogSort.tahunTerbaru,
      );

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(equals(c)));
    });
  });
}
