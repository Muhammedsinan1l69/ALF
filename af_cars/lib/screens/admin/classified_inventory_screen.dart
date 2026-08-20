import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/vehicle.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import '../inventory/vehicle_detail_screen.dart';

class ClassifiedInventoryScreen extends StatelessWidget {
  const ClassifiedInventoryScreen({super.key, required this.type});

  final OwnershipType type;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final vehicles = state.vehicles
        .where((v) => v.ownershipType == type)
        .toList();
    final title = type == OwnershipType.owned
        ? 'Dealership Owned'
        : 'Park & Sale (Consignment)';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: vehicles.isEmpty
          ? EmptyState(
              icon: Icons.directions_car,
              title: 'No vehicles classified as $title',
              subtitle: 'Classification is set in the Add Vehicle wizard.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: vehicles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final vehicle = vehicles[index];
                return Card(
                  child: ListTile(
                    leading: _thumb(vehicle),
                    title: Text(vehicle.title),
                    subtitle: Text(
                      '${formatPrice(vehicle.price)} • ${vehicle.status.label}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            VehicleDetailScreen(vehicleId: vehicle.id),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _thumb(Vehicle vehicle) {
    if (vehicle.photos.isEmpty) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFFE4E8F0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.directions_car, color: Color(0xFF9AA3B2)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.file(
        File(vehicle.photos.first),
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 56,
          height: 56,
          color: const Color(0xFFE4E8F0),
          child: const Icon(Icons.directions_car, color: Color(0xFF9AA3B2)),
        ),
      ),
    );
  }
}
