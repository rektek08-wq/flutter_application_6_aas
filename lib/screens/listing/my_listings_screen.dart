import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/vehicle.dart';
import '../../models/vehicle_enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/my_listings_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/login_prompt.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/vehicle_photo.dart';
import '../vehicle/vehicle_detail_screen.dart';
import 'listing_flow.dart';

/// Tab "Iklan Saya": daftar iklan milik pengguna beserta aksi edit,
/// tandai terjual/tersedia, dan hapus.
class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  String? _activeUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<AuthProvider>().user?.id;
    if (userId == _activeUserId) return;
    _activeUserId = userId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<MyListingsProvider>();
      if (userId == null) {
        provider.clear();
      } else {
        provider.load(sellerId: userId);
      }
    });
  }

  Future<void> _onRefresh(String userId) async {
    final provider = context.read<MyListingsProvider>();
    await provider.refresh(sellerId: userId);
    if (!mounted) return;

    final error = provider.errorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat ulang iklan. $error')),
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

  Future<void> _toggleStatus(Vehicle vehicle) async {
    final provider = context.read<MyListingsProvider>();
    final catalog = context.read<CatalogProvider>();
    final wasAvailable = vehicle.status == ListingStatus.tersedia;

    final error = await provider.toggleStatus(vehicle);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status iklan. $error')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasAvailable
              ? 'Iklan ditandai sebagai Terjual.'
              : 'Iklan dikembalikan ke status Tersedia.',
        ),
      ),
    );
    await catalog.refresh();
  }

  Future<void> _deleteListing(Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus iklan?'),
        content: Text(
          '"${vehicle.title}" beserta seluruh fotonya akan dihapus permanen. '
          'Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brick,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<MyListingsProvider>();
    final catalog = context.read<CatalogProvider>();
    final error = await provider.deleteListing(vehicle.id);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus iklan. $error')));
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Iklan berhasil dihapus.')));
    await catalog.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final provider = context.watch<MyListingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Iklan Saya')),
      body: user == null
          ? const LoginPrompt(
              icon: Icons.sell_outlined,
              title: 'Pasang & Kelola Iklanmu',
              message:
                  'Masuk terlebih dahulu untuk melihat dan mengelola iklan '
                  'kendaraan klasikmu.',
            )
          : _buildBody(context, provider, user.id),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MyListingsProvider provider,
    String userId,
  ) {
    if (provider.vehicles.isNotEmpty) {
      return RefreshIndicator(
        onRefresh: () => _onRefresh(userId),
        color: AppColors.heritageGreen,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: provider.vehicles.length + 1,
          separatorBuilder: (context, index) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            if (index == 0) {
              return _MyListingsHeader(count: provider.vehicles.length);
            }
            final vehicle = provider.vehicles[index - 1];
            return _MyListingCard(
              vehicle: vehicle,
              isBusy: provider.isBusy(vehicle.id),
              onTap: () => _openDetail(vehicle),
              onEdit: () => startEditListingFlow(context, vehicle),
              onToggleStatus: () => _toggleStatus(vehicle),
              onDelete: () => _deleteListing(vehicle),
            );
          },
        ),
      );
    }

    // Data milik pengguna sebelumnya (atau belum dimuat): tampilkan loading
    // sampai pemuatan untuk [userId] selesai.
    if (provider.sellerId != userId) {
      return const LoadingView(message: 'Memuat iklanmu...');
    }
    if (provider.errorMessage != null && !provider.isLoading) {
      return ErrorView(
        title: 'Gagal memuat iklan',
        message: provider.errorMessage!,
        onRetry: () =>
            context.read<MyListingsProvider>().refresh(sellerId: userId),
      );
    }
    if (!provider.hasLoadedOnce) {
      return const LoadingView(message: 'Memuat iklanmu...');
    }

    return RefreshIndicator(
      onRefresh: () => _onRefresh(userId),
      color: AppColors.heritageGreen,
      child: EmptyView(
        icon: Icons.sell_outlined,
        title: 'Belum ada iklan',
        message:
            'Kamu belum memasang iklan kendaraan klasik. Pasang iklan '
            'pertamamu dan temukan pembeli yang tepat.',
        actionLabel: 'Pasang Iklan',
        onAction: () => startCreateListingFlow(context),
      ),
    );
  }
}

class _MyListingsHeader extends StatelessWidget {
  const _MyListingsHeader({required this.count});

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
                  'Iklan Kendaraanmu',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count iklan terpasang • tandai terjual bila sudah laku',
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

class _MyListingCard extends StatelessWidget {
  const _MyListingCard({
    required this.vehicle,
    required this.isBusy,
    required this.onTap,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final Vehicle vehicle;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  static final ButtonStyle _outlinedStyle = OutlinedButton.styleFrom(
    visualDensity: VisualDensity.compact,
    padding: const EdgeInsets.symmetric(horizontal: 12),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cover = vehicle.coverImage;
    final isSold = vehicle.status == ListingStatus.terjual;

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 112,
                      height: 88,
                      child: cover != null
                          ? VehiclePhoto(storagePath: cover.storagePath)
                          : ColoredBox(
                              color: AppColors.surfaceContainer,
                              child: Icon(
                                vehicle.category == VehicleCategory.mobil
                                    ? Icons.directions_car_outlined
                                    : Icons.two_wheeler_outlined,
                                size: 34,
                                color: AppColors.outline,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        StatusBadge(status: vehicle.status, compact: true),
                        const SizedBox(height: 6),
                        Text(
                          vehicle.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatRupiah(vehicle.price),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.heritageGreen,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${vehicle.year} • ${vehicle.city} • '
                          '${vehicle.sortedImages.length} foto',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.inkMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onEdit,
                  style: _outlinedStyle,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onToggleStatus,
                  style: _outlinedStyle,
                  icon: Icon(
                    isSold ? Icons.replay_rounded : Icons.sell_outlined,
                    size: 18,
                  ),
                  label: Text(isSold ? 'Tandai Tersedia' : 'Tandai Terjual'),
                ),
                TextButton.icon(
                  onPressed: isBusy ? null : onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brick,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus'),
                ),
                if (isBusy) ...<Widget>[
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const Text(
                    'Memproses...',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
