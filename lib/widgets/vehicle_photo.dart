import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../services/storage_service.dart';

/// Menampilkan foto kendaraan dari Supabase Storage berdasarkan `storage_path`.
/// URL publik dibentuk oleh [StorageService] (bukan query database).
class VehiclePhoto extends StatelessWidget {
  const VehiclePhoto({
    super.key,
    required this.storagePath,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  final String storagePath;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final imageUrl = context.read<StorageService>().publicUrl(storagePath);

    final image = CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (context, url) => const ColoredBox(
        color: AppColors.surfaceContainer,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      errorWidget: (context, url, error) => const ColoredBox(
        color: AppColors.surfaceContainer,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: AppColors.outline,
            size: 32,
          ),
        ),
      ),
    );

    if (borderRadius == null) return image;
    return ClipRRect(borderRadius: borderRadius!, child: image);
  }
}
