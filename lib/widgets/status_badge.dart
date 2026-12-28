import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/vehicle_enums.dart';

/// Badge status iklan: hijau lembut untuk "Tersedia", abu hangat untuk "Terjual".
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.compact = false});

  final ListingStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isAvailable = status == ListingStatus.tersedia;
    final background = isAvailable ? AppColors.availableBg : AppColors.soldBg;
    final foreground = isAvailable ? AppColors.availableFg : AppColors.soldFg;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 4 : 5,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              status.label,
              style: TextStyle(
                color: foreground,
                fontSize: compact ? 11 : 12,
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
