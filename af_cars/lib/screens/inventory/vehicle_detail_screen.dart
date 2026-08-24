import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/vehicle.dart';
import '../../services/whatsapp_service.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/whatsapp_icon.dart';
import '../test_drives/test_drive_log_in_screen.dart';
import '../test_drives/test_drive_log_out_screen.dart';
import 'add_vehicle_screen.dart';

class VehicleDetailScreen extends StatefulWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  int _photoIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final vehicle = state.vehicleById(widget.vehicleId);

    if (vehicle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Vehicle Details')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Vehicle not found',
          subtitle: 'It may have been removed from inventory.',
        ),
      );
    }

    final activeDrive = state.activeTestDrives
        .where((t) => t.vehicleId == vehicle.id)
        .firstOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vehicle Details'),
        actions: [
          IconButton(
            tooltip: 'Share on WhatsApp',
            onPressed: () => _shareWhatsApp(context, state, vehicle),
            icon: const WhatsAppIcon(size: 20),
          ),
          IconButton(
            tooltip: 'Edit vehicle',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddVehicleScreen(initialVehicle: vehicle),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
          if (state.adminUnlocked)
            PopupMenuButton<String>(
              tooltip: 'More options',
              onSelected: (value) {
                switch (value) {
                  case 'delete':
                    _confirmDelete(context, state, vehicle);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: Colors.red),
                    title: Text(
                      'Delete vehicle',
                      style: TextStyle(color: Colors.red),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _gallery(vehicle),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              vehicle.name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StatusBadge(status: vehicle.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${vehicle.year} • ${vehicle.fuelType.label} • '
                        '${vehicle.transmission.label}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        formatPrice(vehicle.price),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: AppColors.of(context).primaryHover,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _specRow(
                        Icons.calendar_today_outlined,
                        'Year of Manufacture',
                        '${vehicle.year}',
                      ),
                      _specRow(
                        Icons.speed_outlined,
                        'Odometer (Mileage)',
                        formatKm(vehicle.odometerKm),
                      ),
                      _specRow(
                        Icons.local_gas_station_outlined,
                        'Fuel Type',
                        vehicle.fuelType.label,
                      ),
                      _specRow(
                        Icons.settings_outlined,
                        'Transmission',
                        vehicle.transmission.label,
                      ),
                      _specRow(
                        Icons.person_outline,
                        'Owner Count',
                        '${vehicle.ownerCount} Owner${vehicle.ownerCount > 1 ? 's' : ''}',
                      ),
                      _specRow(
                        Icons.confirmation_number_outlined,
                        'Registration',
                        vehicle.registration.isEmpty
                            ? '—'
                            : vehicle.registration,
                      ),
                      _specRow(
                        Icons.location_on_outlined,
                        'Location',
                        vehicle.showroomLocation,
                      ),
                      _specRow(
                        Icons.notes_outlined,
                        'Description',
                        vehicle.condition.isEmpty
                            ? 'No description added.'
                            : vehicle.condition,
                        multiline: true,
                      ),
                    ],
                  ),
                ),
              ),
              if (state.adminUnlocked) ...[
                const SizedBox(height: 12),
                Card(
                  color: AppColors.of(context).primaryLight,
                  child: ListTile(
                    leading: Icon(
                      Icons.admin_panel_settings,
                      color: AppColors.of(context).primaryHover,
                    ),
                    title: const Text('Ownership classification'),
                    subtitle: Text(vehicle.ownershipType.label),
                    trailing: Icon(
                      vehicle.ownershipType == OwnershipType.owned
                          ? Icons.domain
                          : Icons.handshake,
                      color: AppColors.of(context).primaryHover,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vehicle status',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Booked cars stay in the inventory section. '
                          'Marking a car Sold moves it to the Sold section.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final s in [
                              VehicleStatus.available,
                              VehicleStatus.booked,
                              VehicleStatus.sold,
                            ])
                              ChoiceChip(
                                avatar: Icon(switch (s) {
                                  VehicleStatus.available =>
                                    Icons.check_circle_outline,
                                  VehicleStatus.booked =>
                                    Icons.event_available_outlined,
                                  VehicleStatus.onTestDrive =>
                                    Icons.route_outlined,
                                  VehicleStatus.sold => Icons.sell_outlined,
                                }, size: 16),
                                label: Text(s.label),
                                selected: vehicle.status == s,
                                onSelected: (_) =>
                                    _changeStatus(context, state, vehicle, s),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final availableButton = OutlinedButton.icon(
                              onPressed:
                                  vehicle.status == VehicleStatus.available
                                  ? null
                                  : () => _changeStatus(
                                      context,
                                      state,
                                      vehicle,
                                      VehicleStatus.available,
                                    ),
                              icon: const Icon(
                                Icons.check_circle_outline,
                                size: 18,
                              ),
                              label: const Text('Available'),
                            );
                            final bookedButton = FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.of(context)
                                    .badgeBlueBg,
                                foregroundColor: AppColors.of(context)
                                    .badgeBlueText,
                              ),
                              onPressed: vehicle.status == VehicleStatus.booked
                                  ? null
                                  : () => _changeStatus(
                                      context,
                                      state,
                                      vehicle,
                                      VehicleStatus.booked,
                                    ),
                              icon: const Icon(
                                Icons.event_available_outlined,
                                size: 18,
                              ),
                              label: const Text('Booked'),
                            );
                            final soldButton = FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.of(context)
                                    .badgeRedBg,
                                foregroundColor: AppColors.of(context)
                                    .badgeRedText,
                              ),
                              onPressed: vehicle.status == VehicleStatus.sold
                                  ? null
                                  : () => _changeStatus(
                                      context,
                                      state,
                                      vehicle,
                                      VehicleStatus.sold,
                                    ),
                              icon: const Icon(Icons.sell_outlined, size: 18),
                              label: const Text('Sold'),
                            );
                            if (constraints.maxWidth < 560) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  availableButton,
                                  const SizedBox(height: 8),
                                  bookedButton,
                                  const SizedBox(height: 8),
                                  soldButton,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: availableButton),
                                const SizedBox(width: 8),
                                Expanded(child: bookedButton),
                                const SizedBox(width: 8),
                                Expanded(child: soldButton),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _BottomBar(
        vehicle: vehicle,
        onTestDrive:
            state.adminUnlocked && vehicle.status == VehicleStatus.available
            ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TestDriveLogOutScreen(vehicle: vehicle),
                ),
              )
            : state.adminUnlocked &&
                  vehicle.status == VehicleStatus.onTestDrive &&
                  activeDrive != null
            ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TestDriveLogInScreen(entry: activeDrive),
                ),
              )
            : null,
        onViewFullDetails: () => _showFullDetails(context, state, vehicle),
      ),
    );
  }

  Widget _gallery(Vehicle vehicle) {
    final photos = vehicle.photos;
    final current = photos.isEmpty
        ? null
        : photos[_photoIndex.clamp(0, photos.length - 1)];
    final colors = AppColors.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          children: [
            Container(
              height: 260,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),
              ),
              child: current == null
                  ? const Center(
                      child: Icon(
                        Icons.directions_car,
                        size: 64,
                        color: Color(0xFF9AA3B2),
                      ),
                    )
                  : Image.file(
                      File(current),
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.broken_image_outlined, size: 48),
                      ),
                    ),
            ),
            if (photos.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 64,
                child: Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < photos.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _thumb(
                              photos[i],
                              selected: i == _photoIndex,
                              onTap: () => setState(() => _photoIndex = i),
                            ),
                          ),
                        if (photos.length > 4)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _photoIndex = 4),
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppColors.of(context).primaryLight,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.of(context).primary,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    '+${photos.length - 4}',
                                    style: TextStyle(
                                      color: AppColors.of(context).primaryHover,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _thumb(
    String path, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? AppColors.of(context).primary
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(path),
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: const Color(0xFFEFF1F5),
              child: const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      ),
    );
  }

  Widget _specRow(
    IconData icon,
    String label,
    String value, {
    bool multiline = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.of(context).background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 17,
              color: AppColors.of(context).primaryHover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFullDetails(BuildContext context, AppState state, Vehicle vehicle) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.name,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (vehicle.registration.isNotEmpty)
                  _detailLine(
                    'Registration',
                    vehicle.registration,
                    Icons.confirmation_number_outlined,
                  ),
                _detailLine(
                  'Showroom Location',
                  vehicle.showroomLocation,
                  Icons.location_on_outlined,
                ),
                _detailLine(
                  'Odometer',
                  formatKm(vehicle.odometerKm),
                  Icons.speed_outlined,
                ),
                _detailLine(
                  'Owner Count',
                  '${vehicle.ownerCount} Owner${vehicle.ownerCount > 1 ? 's' : ''}',
                  Icons.person_outline,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Condition & Notes',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 6),
                Text(
                  vehicle.condition.isEmpty
                      ? 'Excellent condition. Fully inspected and ready for test drive.'
                      : vehicle.condition,
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _shareWhatsApp(context, state, vehicle);
                    },
                    icon: const WhatsAppIcon(size: 18),
                    label: const Text('Share on WhatsApp'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailLine(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.of(context).textSecondary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              fontSize: 13,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _shareWhatsApp(BuildContext context, AppState state, Vehicle vehicle) {
    final phoneController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Share on WhatsApp'),
        content: TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Customer phone number',
            hintText: 'e.g. 98765 43210',
            prefixIcon: Icon(Icons.phone),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final phone = phoneController.text;
              if (!isPhoneValid(phone)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Enter a valid phone number.')),
                );
                return;
              }
              Navigator.of(dialogContext).pop();
              final ok = await WhatsAppService.shareVehicle(
                phone,
                vehicle,
                showroomName: state.settings.showroomName,
              );
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('WhatsApp is not available on this device.'),
                  ),
                );
              }
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  Future<void> _changeStatus(
    BuildContext context,
    AppState state,
    Vehicle vehicle,
    VehicleStatus status,
  ) async {
    if (status == VehicleStatus.sold) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(
            Icons.sell_outlined,
            color: Color(0xFFB42318),
            size: 30,
          ),
          title: const Text('Mark as Sold?'),
          content: Text(
            '${vehicle.title} will move to the Sold section of your inventory.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB42318),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Mark Sold'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    state.setVehicleStatus(vehicle.id, status);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == VehicleStatus.sold
                ? '${vehicle.title} moved to Sold section.'
                : '${vehicle.title} marked as ${status.label}.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState state,
    Vehicle vehicle,
  ) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete vehicle?'),
        content: Text('${vehicle.title} will be removed from inventory.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      state.deleteVehicle(vehicle.id);
      navigator.pop();
    }
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.vehicle,
    required this.onTestDrive,
    required this.onViewFullDetails,
  });

  final Vehicle vehicle;
  final VoidCallback? onTestDrive;
  final VoidCallback onViewFullDetails;

  @override
  Widget build(BuildContext context) {
    final label = switch (vehicle.status) {
      VehicleStatus.available => 'Test Drive',
      VehicleStatus.onTestDrive => 'Log In / Return',
      VehicleStatus.booked => 'Not Available',
      VehicleStatus.sold => 'Not Available',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        border: Border(top: BorderSide(color: AppColors.of(context).border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onViewFullDetails,
                child: const Text('View Full Details'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: onTestDrive == null
                  ? OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: Text(
                        vehicle.status == VehicleStatus.available
                            ? 'Admin Only'
                            : 'Not Available',
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: onTestDrive,
                      icon: Icon(
                        vehicle.status == VehicleStatus.onTestDrive
                            ? Icons.login
                            : Icons.key,
                        size: 18,
                      ),
                      label: Text(label),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
