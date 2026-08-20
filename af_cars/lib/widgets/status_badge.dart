import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/vehicle.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final VehicleStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground) = switch (status) {
      VehicleStatus.available =>
        (colors.badgeGreenBg, colors.badgeGreenText),
      VehicleStatus.onTestDrive =>
        (colors.badgeOrangeBg, colors.badgeOrangeText),
      VehicleStatus.booked =>
        (colors.badgeBlueBg, colors.badgeBlueText),
      VehicleStatus.sold =>
        (colors.border, colors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
