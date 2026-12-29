import 'package:flutter/material.dart';
import 'package:flutter_application_6_aas/config/app_theme.dart';
import 'package:flutter_application_6_aas/models/vehicle.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_application_6_aas/widgets/state_views.dart';
import 'package:flutter_application_6_aas/widgets/status_badge.dart';
import 'package:flutter_application_6_aas/widgets/vehicle_card.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  );
}

/// Kartu katalog tingginya mengikuti isi (di aplikasi berada di dalam ListView),
/// jadi di test dibungkus scroll view agar tidak dipaksa setinggi layar.
Widget _wrapScrollable(Widget child) {
  return _wrap(
    SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
  );
}

Vehicle _vehicle({ListingStatus status = ListingStatus.tersedia}) {
  return Vehicle(
    id: 'v1',
    sellerId: 'u1',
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
    status: status,
    createdAt: DateTime(2026, 12, 20),
    updatedAt: DateTime(2026, 12, 20),
  );
}

void main() {
  testWidgets('StatusBadge menampilkan label sesuai status', (tester) async {
    await tester.pumpWidget(
      _wrap(const StatusBadge(status: ListingStatus.tersedia)),
    );
    expect(find.text('Tersedia'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const StatusBadge(status: ListingStatus.terjual)),
    );
    expect(find.text('Terjual'), findsOneWidget);
  });

  testWidgets('VehicleCard menampilkan data utama dan memicu onTap', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrapScrollable(
        VehicleCard(vehicle: _vehicle(), onTap: () => tapped = true),
      ),
    );

    expect(find.text('Toyota Corolla 1983 Sedan'), findsOneWidget);
    expect(find.text('Rp 125.000.000'), findsOneWidget);
    expect(find.text('Yogyakarta'), findsOneWidget);
    expect(find.text('1983'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);

    await tester.tap(find.text('Toyota Corolla 1983 Sedan'));
    expect(tapped, isTrue);
  });

  testWidgets('VehicleCard menandai kendaraan terjual', (tester) async {
    await tester.pumpWidget(
      _wrapScrollable(
        VehicleCard(
          vehicle: _vehicle(status: ListingStatus.terjual),
          onTap: () {},
        ),
      ),
    );

    expect(find.text('TERJUAL'), findsOneWidget);
    expect(find.text('Terjual'), findsOneWidget);
  });

  testWidgets('VehicleCard menampilkan tombol hati dan tidak memicu onTap', (
    tester,
  ) async {
    var cardTapped = false;
    var favoriteTapped = false;
    await tester.pumpWidget(
      _wrapScrollable(
        VehicleCard(
          vehicle: _vehicle(),
          onTap: () => cardTapped = true,
          isFavorite: true,
          onFavoriteTap: () => favoriteTapped = true,
        ),
      ),
    );

    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel('Hapus Toyota Corolla 1983 Sedan dari favorit'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.favorite_rounded));
    expect(favoriteTapped, isTrue);
    expect(cardTapped, isFalse);
  });

  testWidgets('VehicleCard tanpa onFavoriteTap tidak menampilkan hati', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapScrollable(VehicleCard(vehicle: _vehicle(), onTap: () {})),
    );

    expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);
  });

  testWidgets('ErrorView menampilkan pesan dan tombol retry berfungsi', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      _wrap(
        ErrorView(
          message: 'Tidak dapat terhubung ke server.',
          onRetry: () => retried = true,
        ),
      ),
    );

    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    expect(retried, isTrue);
  });

  testWidgets('EmptyView menampilkan aksi bila diberikan', (tester) async {
    var acted = false;
    await tester.pumpWidget(
      _wrap(
        EmptyView(
          icon: Icons.directions_car_outlined,
          title: 'Belum ada kendaraan klasik',
          message: 'Jadilah yang pertama memasang iklan.',
          actionLabel: 'Pasang Iklan',
          onAction: () => acted = true,
        ),
      ),
    );

    expect(find.text('Belum ada kendaraan klasik'), findsOneWidget);
    await tester.tap(find.text('Pasang Iklan'));
    expect(acted, isTrue);
  });

  testWidgets('LoadingView dan ComingSoonView tampil sesuai teks', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const LoadingView(message: 'Memuat katalog...')),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat katalog...'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        const ComingSoonView(
          icon: Icons.favorite_border_rounded,
          title: 'Favorit Segera Hadir',
          message: 'Segera tersedia.',
        ),
      ),
    );
    expect(find.text('Favorit Segera Hadir'), findsOneWidget);
  });
}
