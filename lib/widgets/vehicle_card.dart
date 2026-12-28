import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/vehicle.dart';
import '../models/vehicle_enums.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';
import 'vehicle_photo.dart';

/// Kartu listing untuk katalog/favorit: foto utama, badge status, tombol
/// favorit (opsional), judul, tahun, kota, dan harga.
class VehicleCard extends StatelessWidget {
  const VehicleCard({
    super.key,
    required this.vehicle,
    required this.onTap,
    this.isFavorite = false,
    this.onFavoriteTap,
  });

  final Vehicle vehicle;
  final VoidCallback onTap;
  final bool isFavorite;

  /// Bila diisi, tombol hati tampil di pojok kanan atas foto.
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cover = vehicle.coverImage;
    final isSold = vehicle.status == ListingStatus.terjual;

    return Semantics(
      button: true,
      label:
          '${vehicle.title}, ${vehicle.year}, ${vehicle.city}, '
          '${formatRupiah(vehicle.price)}, ${vehicle.status.label}',
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (cover != null)
                      VehiclePhoto(storagePath: cover.storagePath)
                    else
                      ColoredBox(
                        color: AppColors.surfaceContainer,
                        child: Icon(
                          vehicle.category == VehicleCategory.mobil
                              ? Icons.directions_car_outlined
                              : Icons.two_wheeler_outlined,
                          size: 48,
                          color: AppColors.outline,
                        ),
                      ),
                    if (isSold) const ColoredBox(color: Color(0x73000000)),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Row(
                        children: <Widget>[
                          StatusBadge(status: vehicle.status),
                          const SizedBox(width: 6),
                          _CategoryTag(category: vehicle.category),
                        ],
                      ),
                    ),
                    if (onFavoriteTap != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _FavoriteButton(
                          vehicleTitle: vehicle.title,
                          isFavorite: isFavorite,
                          onTap: onFavoriteTap!,
                        ),
                      ),
                    if (isSold) const Center(child: _SoldStamp()),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vehicle.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${vehicle.year}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            vehicle.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formatRupiah(vehicle.price),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.heritageGreen,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.vehicleTitle,
    required this.isFavorite,
    required this.onTap,
  });

  final String vehicleTitle;
  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isFavorite
          ? 'Hapus $vehicleTitle dari favorit'
          : 'Simpan $vehicleTitle ke favorit',
      child: Material(
        color: isFavorite ? AppColors.surface : const Color(0x99000000),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(
              isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 21,
              color: isFavorite ? AppColors.brick : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryTag extends StatelessWidget {
  const _CategoryTag({required this.category});

  final VehicleCategory category;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xB323211D),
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
              color: Colors.white,
            ),
            const SizedBox(width: 5),
            Text(
              category.shortLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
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

class _SoldStamp extends StatelessWidget {
  const _SoldStamp();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.09,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'TERJUAL',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }
}
