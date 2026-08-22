import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/vehicle.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final VehicleStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground, icon) = switch (status) {
      VehicleStatus.available =>
        (colors.badgeGreenBg, colors.badgeGreenText, Icons.check_circle),
      VehicleStatus.onTestDrive =>
        (colors.badgeOrangeBg, colors.badgeOrangeText, Icons.route),
      VehicleStatus.booked =>
        (colors.badgeBlueBg, colors.badgeBlueText, Icons.event_available),
      VehicleStatus.sold =>
        (colors.badgeRedBg, colors.badgeRedText, Icons.sell),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
