import 'package:flutter/material.dart';
import 'package:flutter_application_6_aas/config/app_theme.dart';
import 'package:flutter_application_6_aas/models/catalog_query.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_application_6_aas/widgets/catalog_filter_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

/// Membuka bottom sheet filter lewat tombol, lalu mengembalikan query hasil.
Widget _host({
  required CatalogQuery initial,
  required void Function(CatalogQuery?) onResult,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () async {
              final result = await showCatalogFilterSheet(context, initial);
              onResult(result);
            },
            child: const Text('Buka Filter'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('menerapkan kategori dan rentang harga yang valid', (
    tester,
  ) async {
    CatalogQuery? result;
    await tester.pumpWidget(
      _host(
        initial: const CatalogQuery(
          keyword: 'corolla',
          sort: CatalogSort.tahunTerbaru,
        ),
        onResult: (value) => result = value,
      ),
    );

    await tester.tap(find.text('Buka Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Filter Katalog'), findsOneWidget);
    await tester.tap(find.text('Motor Klasik'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga minimum'),
      '50000000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga maksimum'),
      '150000000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tahun minimum'),
      '1970',
    );
    await tester.ensureVisible(find.text('Terapkan Filter'));
    await tester.tap(find.text('Terapkan Filter'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.keyword, 'corolla');
    expect(result!.sort, CatalogSort.tahunTerbaru);
    expect(result!.category, VehicleCategory.motor);
    expect(result!.minPrice, 50000000);
    expect(result!.maxPrice, 150000000);
    expect(result!.minYear, 1970);
    expect(result!.maxYear, isNull);
  });

  testWidgets('menolak harga minimum yang melebihi harga maksimum', (
    tester,
  ) async {
    CatalogQuery? result;
    var closed = false;
    await tester.pumpWidget(
      _host(
        initial: const CatalogQuery(),
        onResult: (value) {
          result = value;
          closed = true;
        },
      ),
    );

    await tester.tap(find.text('Buka Filter'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga minimum'),
      '200000000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga maksimum'),
      '100000000',
    );
    await tester.ensureVisible(find.text('Terapkan Filter'));
    await tester.tap(find.text('Terapkan Filter'));
    await tester.pumpAndSettle();

    expect(
      find.text('Harga minimum tidak boleh melebihi Harga maksimum.'),
      findsOneWidget,
    );
    expect(closed, isFalse);
    expect(result, isNull);

    // Tutup sheet lewat tombol tutup: tidak mengubah filter.
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('menolak tahun di luar rentang wajar', (tester) async {
    await tester.pumpWidget(
      _host(initial: const CatalogQuery(), onResult: (_) {}),
    );

    await tester.tap(find.text('Buka Filter'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tahun minimum'),
      '1800',
    );
    await tester.ensureVisible(find.text('Terapkan Filter'));
    await tester.tap(find.text('Terapkan Filter'));
    await tester.pumpAndSettle();

    expect(
      find.text('Tahun harus antara 1900 dan ${DateTime.now().year}.'),
      findsOneWidget,
    );
  });

  testWidgets('reset mengosongkan pilihan filter di sheet', (tester) async {
    CatalogQuery? result;
    await tester.pumpWidget(
      _host(
        initial: const CatalogQuery(
          category: VehicleCategory.mobil,
          minPrice: 100000000,
          minYear: 1980,
        ),
        onResult: (value) => result = value,
      ),
    );

    await tester.tap(find.text('Buka Filter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Terapkan Filter'));
    await tester.tap(find.text('Terapkan Filter'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.activeFilterCount, 0);
    expect(result!.keyword, '');
  });

  testWidgets('sheet urutan mengembalikan pilihan yang ditekan', (
    tester,
  ) async {
    CatalogSort? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  selected = await showCatalogSortSheet(
                    context,
                    CatalogSort.terbaru,
                  );
                },
                child: const Text('Buka Urutan'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Urutan'));
    await tester.pumpAndSettle();
    expect(find.text('Urutkan Katalog'), findsOneWidget);
    expect(find.text('Terbaru'), findsOneWidget);
    expect(find.text('Harga Terendah'), findsOneWidget);

    await tester.tap(find.text('Harga Tertinggi'));
    await tester.pumpAndSettle();
    expect(selected, CatalogSort.hargaTertinggi);
  });
}
