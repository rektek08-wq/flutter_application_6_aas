import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/profile.dart';
import '../../models/vehicle.dart';
import '../../models/vehicle_enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/vehicle_detail_provider.dart';
import '../../services/external_link_service.dart';
import '../../services/vehicle_service.dart';
import '../../utils/formatters.dart';
import '../../utils/phone_utils.dart';
import '../../widgets/contact_seller_bar.dart';
import '../../widgets/spec_tile.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/vehicle_gallery.dart';
import '../favorites/favorite_flow.dart';

/// Layar detail kendaraan. Provider dibuat per layar dan langsung memuat data.
class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<VehicleDetailProvider>(
      create: (context) =>
          VehicleDetailProvider(context.read<VehicleService>(), vehicleId)
            ..load(),
      child: const _VehicleDetailView(),
    );
  }
}

class _VehicleDetailView extends StatelessWidget {
  const _VehicleDetailView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VehicleDetailProvider>();
    final vehicle = provider.vehicle;
    final userId = context.watch<AuthProvider>().user?.id;
    final favorites = context.watch<FavoritesProvider>();
    final isFavorite = vehicle != null && favorites.isFavorite(vehicle.id);

    Widget body;
    if (vehicle != null) {
      body = _DetailContent(vehicle: vehicle);
    } else if (provider.errorMessage != null && !provider.isLoading) {
      body = ErrorView(
        title: 'Gagal memuat detail',
        message: provider.errorMessage!,
        onRetry: () => context.read<VehicleDetailProvider>().load(),
      );
    } else if (provider.notFound && !provider.isLoading) {
      body = EmptyView(
        icon: Icons.search_off_rounded,
        title: 'Iklan tidak ditemukan',
        message: 'Iklan mungkin sudah dihapus oleh penjual.',
        actionLabel: 'Kembali',
        actionIcon: Icons.arrow_back_rounded,
        onAction: () => Navigator.of(context).maybePop(),
      );
    } else {
      body = const LoadingView(message: 'Memuat detail kendaraan...');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kendaraan'),
        actions: <Widget>[
          if (vehicle != null)
            IconButton(
              onPressed: () => toggleFavoriteFlow(context, vehicle),
              tooltip: isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
              icon: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: isFavorite ? AppColors.brick : AppColors.ink,
              ),
            ),
        ],
      ),
      body: body,
      bottomNavigationBar: vehicle == null
          ? null
          : ContactSellerBar(
              vehicle: vehicle,
              isOwner: vehicle.isOwnedBy(userId),
              launcher: context.read<ExternalLinkService>().openExternal,
            ),
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userId = context.watch<AuthProvider>().user?.id;
    final isOwner = vehicle.isOwnedBy(userId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      children: <Widget>[
        VehicleGallery(images: vehicle.sortedImages),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            StatusBadge(status: vehicle.status),
            const SizedBox(width: 8),
            _CategoryChip(category: vehicle.category),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          vehicle.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formatRupiah(vehicle.price),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.heritageGreen,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: <Widget>[
            _MetaItem(
              icon: Icons.calendar_today_outlined,
              text: 'Tahun ${vehicle.year}',
            ),
            _MetaItem(icon: Icons.location_on_outlined, text: vehicle.city),
            _MetaItem(
              icon: Icons.schedule_rounded,
              text: 'Dipasang ${formatTanggal(vehicle.createdAt)}',
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Spesifikasi Klasik'),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                SizedBox(
                  width: tileWidth,
                  child: SpecTile(
                    icon: Icons.speed_rounded,
                    label: 'Kapasitas Mesin',
                    value: formatCc(vehicle.cc),
                  ),
                ),
                SizedBox(
                  width: tileWidth,
                  child: SpecTile(
                    icon: Icons.swap_vert_rounded,
                    label: 'Transmisi',
                    value: vehicle.transmission.label,
                  ),
                ),
                SizedBox(
                  width: tileWidth,
                  child: SpecTile(
                    icon: Icons.article_outlined,
                    label: 'Status Surat',
                    value: vehicle.documentStatus.label,
                  ),
                ),
                SizedBox(
                  width: tileWidth,
                  child: SpecTile(
                    icon: Icons.verified_outlined,
                    label: 'Kondisi',
                    value: vehicle.condition.label,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Deskripsi'),
        const SizedBox(height: 10),
        Text(
          vehicle.description.trim().isEmpty
              ? 'Penjual belum menambahkan deskripsi.'
              : vehicle.description.trim(),
          style: theme.textTheme.bodyMedium?.copyWith(
            height: 1.65,
            color: AppColors.inkMuted,
          ),
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Penjual'),
        const SizedBox(height: 12),
        _SellerCard(vehicle: vehicle, isOwner: isOwner),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.brass,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.2),
        ),
      ],
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: AppColors.inkMuted),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});

  final VehicleCategory category;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.brassContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              category == VehicleCategory.mobil
                  ? Icons.directions_car_filled_rounded
                  : Icons.two_wheeler_rounded,
              size: 13,
              color: AppColors.onBrassContainer,
            ),
            const SizedBox(width: 5),
            Text(
              category.label,
              style: const TextStyle(
                color: AppColors.onBrassContainer,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerCard extends StatelessWidget {
  const _SellerCard({required this.vehicle, required this.isOwner});

  final Vehicle vehicle;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Profile? seller = vehicle.seller;
    final name = seller?.displayName ?? 'Penjual';
    final initial = seller?.initial ?? 'P';
    final whatsapp = seller?.whatsapp.trim() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.primaryContainer,
              child: Text(
                initial,
                style: const TextStyle(
                  color: AppColors.heritageGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isOwner) ...<Widget>[
                        const SizedBox(width: 8),
                        const _OwnerTag(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  _SellerInfoRow(
                    icon: Icons.location_on_outlined,
                    text: vehicle.city,
                  ),
                  const SizedBox(height: 4),
                  _SellerInfoRow(
                    icon: Icons.chat_outlined,
                    text: whatsapp.isEmpty
                        ? 'WhatsApp belum diisi'
                        : 'WhatsApp: ${formatWhatsAppDisplay(whatsapp)}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerInfoRow extends StatelessWidget {
  const _SellerInfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: AppColors.inkMuted),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _OwnerTag extends StatelessWidget {
  const _OwnerTag();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.brassContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          'Iklan milikmu',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.onBrassContainer,
          ),
        ),
      ),
    );
  }
}
