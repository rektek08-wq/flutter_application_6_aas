import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/vehicle.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/login_prompt.dart';
import '../../widgets/state_views.dart';
import '../../widgets/vehicle_card.dart';
import '../vehicle/vehicle_detail_screen.dart';
import 'favorite_flow.dart';

/// Tab "Favorit": daftar kendaraan favorit milik pengguna yang sedang masuk.
/// Tamu diarahkan untuk masuk lebih dulu.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, this.onBrowseCatalog});

  /// Aksi pada keadaan kosong untuk berpindah ke tab Katalog.
  final VoidCallback? onBrowseCatalog;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String? _activeUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<AuthProvider>().user?.id;
    if (userId == _activeUserId) return;
    _activeUserId = userId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FavoritesProvider>();
      if (userId == null) {
        provider.clear();
      } else {
        provider.load(userId: userId);
      }
    });
  }

  Future<void> _onRefresh(String userId) async {
    final provider = context.read<FavoritesProvider>();
    await provider.refresh(userId: userId);
    if (!mounted) return;

    final error = provider.errorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat ulang favorit. $error')),
      );
    }
  }

  void _openDetail(Vehicle vehicle) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VehicleDetailScreen(vehicleId: vehicle.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final provider = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: user == null
          ? const LoginPrompt(
              icon: Icons.favorite_border_rounded,
              title: 'Simpan Kendaraan Favoritmu',
              message:
                  'Masuk terlebih dahulu untuk menyimpan dan melihat daftar '
                  'kendaraan favoritmu.',
            )
          : _buildBody(context, provider, user.id),
    );
  }

  Widget _buildBody(
    BuildContext context,
    FavoritesProvider provider,
    String userId,
  ) {
    if (provider.vehicles.isNotEmpty) {
      return RefreshIndicator(
        onRefresh: () => _onRefresh(userId),
        color: AppColors.heritageGreen,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: provider.vehicles.length + 1,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            if (index == 0) {
              return _FavoritesHeader(count: provider.vehicles.length);
            }
            final vehicle = provider.vehicles[index - 1];
            return VehicleCard(
              vehicle: vehicle,
              isFavorite: true,
              onTap: () => _openDetail(vehicle),
              onFavoriteTap: () => toggleFavoriteFlow(context, vehicle),
            );
          },
        ),
      );
    }

    // Data milik pengguna sebelumnya (atau belum dimuat): tampilkan loading
    // sampai pemuatan untuk [userId] selesai.
    if (provider.userId != userId) {
      return const LoadingView(message: 'Memuat favorit...');
    }
    if (provider.errorMessage != null && !provider.isLoading) {
      return ErrorView(
        title: 'Gagal memuat favorit',
        message: provider.errorMessage!,
        onRetry: () =>
            context.read<FavoritesProvider>().refresh(userId: userId),
      );
    }
    if (!provider.hasLoadedOnce) {
      return const LoadingView(message: 'Memuat favorit...');
    }

    final browse = widget.onBrowseCatalog;
    return RefreshIndicator(
      onRefresh: () => _onRefresh(userId),
      color: AppColors.heritageGreen,
      child: EmptyView(
        icon: Icons.favorite_border_rounded,
        title: 'Belum ada favorit',
        message:
            'Tekan ikon hati di kartu katalog atau halaman detail untuk '
            'menyimpan kendaraan klasik impianmu di sini.',
        actionLabel: browse == null ? null : 'Jelajahi Katalog',
        actionIcon: Icons.storefront_outlined,
        onAction: browse,
      ),
    );
  }
}

class _FavoritesHeader extends StatelessWidget {
  const _FavoritesHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Kendaraan Favoritmu',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  count == 1
                      ? '1 kendaraan tersimpan'
                      : '$count kendaraan tersimpan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkMuted,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.brass,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
