import 'package:flutter/material.dart';
import 'package:flutter_application_6_aas/config/app_theme.dart';
import 'package:flutter_application_6_aas/models/profile.dart';
import 'package:flutter_application_6_aas/models/vehicle.dart';
import 'package:flutter_application_6_aas/models/vehicle_enums.dart';
import 'package:flutter_application_6_aas/widgets/contact_seller_bar.dart';
import 'package:flutter_test/flutter_test.dart';

Vehicle _vehicle({
  String whatsapp = '6281234567890',
  ListingStatus status = ListingStatus.tersedia,
}) {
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
    seller: Profile(
      id: 'u1',
      fullName: 'Budi Santoso',
      city: 'Yogyakarta',
      whatsapp: whatsapp,
    ),
  );
}

Widget _wrap(
  Vehicle vehicle, {
  required bool isOwner,
  required Future<bool> Function(Uri) launcher,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: const Center(child: Text('Konten detail')),
      bottomNavigationBar: ContactSellerBar(
        vehicle: vehicle,
        isOwner: isOwner,
        launcher: launcher,
      ),
    ),
  );
}

void main() {
  testWidgets('tidak tampil untuk pemilik iklan', (tester) async {
    await tester.pumpWidget(
      _wrap(_vehicle(), isOwner: true, launcher: (_) async => true),
    );

    expect(find.text('Hubungi via WhatsApp'), findsNothing);
  });

  testWidgets('tidak tampil bila nomor WhatsApp penjual kosong', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _vehicle(whatsapp: ''),
        isOwner: false,
        launcher: (_) async => true,
      ),
    );

    expect(find.text('Hubungi via WhatsApp'), findsNothing);
  });

  testWidgets('membuka wa.me dengan pesan iklan saat tombol ditekan', (
    tester,
  ) async {
    Uri? launched;
    await tester.pumpWidget(
      _wrap(
        _vehicle(),
        isOwner: false,
        launcher: (uri) async {
          launched = uri;
          return true;
        },
      ),
    );

    expect(find.text('Hubungi via WhatsApp'), findsOneWidget);
    await tester.tap(find.text('Hubungi via WhatsApp'));
    await tester.pumpAndSettle();

    expect(launched, isNotNull);
    expect(launched!.host, 'wa.me');
    expect(launched!.path, '/6281234567890');
    final message = launched!.queryParameters['text'] ?? '';
    expect(message, contains('Budi Santoso'));
    expect(message, contains('Toyota Corolla 1983 Sedan'));
    expect(message, contains('Rp 125.000.000'));
    expect(find.textContaining('Tidak dapat membuka WhatsApp'), findsNothing);
  });

  testWidgets('menampilkan pesan bila tautan gagal dibuka', (tester) async {
    await tester.pumpWidget(
      _wrap(_vehicle(), isOwner: false, launcher: (_) async => false),
    );

    await tester.tap(find.text('Hubungi via WhatsApp'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak dapat membuka WhatsApp'), findsOneWidget);
  });

  testWidgets('menampilkan pesan bila launcher melempar error', (tester) async {
    await tester.pumpWidget(
      _wrap(
        _vehicle(),
        isOwner: false,
        launcher: (_) async => throw Exception('tidak ada aplikasi'),
      ),
    );

    await tester.tap(find.text('Hubungi via WhatsApp'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak dapat membuka WhatsApp'), findsOneWidget);
  });

  testWidgets('menampilkan catatan untuk iklan yang sudah terjual', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _vehicle(status: ListingStatus.terjual),
        isOwner: false,
        launcher: (_) async => true,
      ),
    );

    expect(find.textContaining('sudah ditandai terjual'), findsOneWidget);
    expect(find.text('Hubungi via WhatsApp'), findsOneWidget);
  });
}
