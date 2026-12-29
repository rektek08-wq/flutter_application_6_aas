import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../auth/login_screen.dart';

/// Aksi ikon hati: tamu diminta masuk lebih dulu, lalu kendaraan disimpan
/// atau dihapus dari favorit dengan snackbar hasil.
Future<void> toggleFavoriteFlow(BuildContext context, Vehicle vehicle) async {
  final auth = context.read<AuthProvider>();
  final favorites = context.read<FavoritesProvider>();
  final messenger = ScaffoldMessenger.of(context);
  var justLoggedIn = false;

  var userId = auth.user?.id;
  if (userId == null) {
    final loggedIn = await Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => const LoginScreen(
              reason:
                  'Masuk terlebih dahulu untuk menyimpan kendaraan favorit.',
            ),
          ),
        );
    if (!context.mounted || loggedIn != true) return;

    userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;
    justLoggedIn = true;
  }

  if (favorites.userId != userId || favorites.isLoading) {
    await favorites.load(userId: userId);
    if (!context.mounted) return;
  }

  // Bila baru masuk dan kendaraan ini sudah tersimpan sebelumnya, jangan
  // justru dihapus — cukup pastikan ikonnya terisi.
  if (justLoggedIn && favorites.isFavorite(vehicle.id)) {
    messenger.showSnackBar(
      SnackBar(content: Text('"${vehicle.title}" sudah ada di favoritmu.')),
    );
    return;
  }

  final wasFavorite = favorites.isFavorite(vehicle.id);
  final error = await favorites.toggle(vehicle);
  if (error != null) {
    messenger.showSnackBar(
      SnackBar(content: Text('Gagal memperbarui favorit. $error')),
    );
    return;
  }

  messenger.showSnackBar(
    SnackBar(
      content: Text(
        wasFavorite
            ? '"${vehicle.title}" dihapus dari favorit.'
            : '"${vehicle.title}" disimpan ke favorit.',
      ),
    ),
  );
}
