import 'dart:io';

import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';
import '../data/models/vehicle.dart';
import 'status_badge.dart';

class VehicleCard extends StatelessWidget {
  const VehicleCard({super.key, required this.vehicle, this.onTap});

  final Vehicle vehicle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: _photo(),
                ),
                Positioned(top: 8, right: 8, child: StatusBadge(status: vehicle.status)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${vehicle.fuelType.label} • ${vehicle.transmission.label} • ${formatKm(vehicle.odometerKm)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatPrice(vehicle.price),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photo() {
    if (vehicle.photos.isEmpty) {
      return Container(
        color: const Color(0xFFE4E8F0),
        child: const Center(
          child: Icon(Icons.directions_car, size: 48, color: Color(0xFF9AA3B2)),
        ),
      );
    }
    return Image.file(
      File(vehicle.photos.first),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: const Color(0xFFE4E8F0),
        child: const Center(
          child: Icon(Icons.directions_car, size: 48, color: Color(0xFF9AA3B2)),
        ),
      ),
    );
  }
}
