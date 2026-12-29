import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/my_listings_provider.dart';
import '../auth/login_screen.dart';
import 'listing_form_screen.dart';

/// Alur "Pasang Iklan": pastikan pengguna sudah masuk, buka form, lalu
/// segarkan katalog dan daftar "Iklan Saya" setelah iklan berhasil dibuat.
///
/// Mengembalikan `true` bila iklan berhasil dibuat.
Future<bool> startCreateListingFlow(BuildContext context) async {
  final auth = context.read<AuthProvider>();

  if (!auth.isLoggedIn) {
    final loggedIn = await Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => const LoginScreen(
              reason: 'Masuk terlebih dahulu untuk memasang iklan.',
            ),
          ),
        );
    if (!context.mounted || loggedIn != true) return false;
  }

  // Login bisa berhasil tetapi profil belum lengkap. Dalam kondisi itu
  // AuthGate sudah menampilkan layar "Lengkapi Profil", jadi form iklan
  // tidak boleh dibuka dulu.
  if (!auth.hasCompleteProfile) return false;

  final created = await Navigator.of(context, rootNavigator: true)
      .push<Vehicle>(
        MaterialPageRoute<Vehicle>(builder: (_) => const ListingFormScreen()),
      );
  if (!context.mounted || created == null) return false;

  await context.read<CatalogProvider>().refresh();
  if (!context.mounted) return true;

  final userId = context.read<AuthProvider>().user?.id;
  if (userId != null) {
    await context.read<MyListingsProvider>().refresh(sellerId: userId);
  }
  if (!context.mounted) return true;

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Iklan berhasil dipasang dan sudah tampil di katalog.'),
    ),
  );
  return true;
}

/// Alur edit iklan dari tab "Iklan Saya". Mengembalikan iklan terbaru bila
/// berhasil disimpan, atau `null` bila dibatalkan/gagal.
Future<Vehicle?> startEditListingFlow(
  BuildContext context,
  Vehicle vehicle,
) async {
  final updated = await Navigator.of(context, rootNavigator: true)
      .push<Vehicle>(
        MaterialPageRoute<Vehicle>(
          builder: (_) => ListingFormScreen(vehicle: vehicle),
        ),
      );
  if (!context.mounted || updated == null) return null;

  context.read<MyListingsProvider>().replaceVehicle(updated);
  await context.read<CatalogProvider>().refresh();
  if (!context.mounted) return updated;

  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Iklan berhasil diperbarui.')));
  return updated;
}
