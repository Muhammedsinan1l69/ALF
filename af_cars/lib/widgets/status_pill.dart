import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/vehicle_model.dart';

/// Pill badge for a vehicle status (Available / On Test Drive / Booked / Sold).
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status, this.compact = false});

  final VehicleStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground) = switch (status) {
      VehicleStatus.available =>
        (colors.badgeGreenBg, colors.badgeGreenText),
      VehicleStatus.onTestDrive =>
        (colors.badgeOrangeBg, colors.badgeOrangeText),
      VehicleStatus.booked => (colors.badgeBlueBg, colors.badgeBlueText),
      VehicleStatus.sold => (colors.badgeRedBg, colors.badgeRedText),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: foreground, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: foreground,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
