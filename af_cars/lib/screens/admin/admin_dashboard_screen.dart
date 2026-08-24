import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/vehicle.dart';
import '../../state/app_state.dart';
import '../inventory/add_vehicle_screen.dart';
import '../test_drives/test_drives_tab.dart';
import 'classified_inventory_screen.dart';
import 'forgot_pin_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            tooltip: 'Reset PIN',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ForgotPinScreen())),
            icon: const Icon(Icons.lock_reset_outlined),
          ),
          IconButton(
            tooltip: 'Lock admin mode',
            onPressed: state.lockAdmin,
            icon: const Icon(Icons.lock_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = <Widget>[
                _MetricCard(
                  label: 'Total Vehicles',
                  value: state.totalVehicles,
                  icon: Icons.directions_car,
                  color: theme.colorScheme.primary,
                  onTap: null,
                ),
                _MetricCard(
                  label: 'Dealership Owned',
                  value: state.ownedCount,
                  icon: Icons.domain,
                  color: const Color(0xFF1B7A3D),
                  onTap: () => _openClassified(context, OwnershipType.owned),
                ),
                _MetricCard(
                  label: 'Park & Sale',
                  value: state.parkAndSaleCount,
                  icon: Icons.handshake,
                  color: const Color(0xFFB25E00),
                  onTap: () =>
                      _openClassified(context, OwnershipType.parkAndSale),
                ),
              ];
              if (constraints.maxWidth >= 720) {
                return Row(
                  children: [
                    for (final (i, card) in cards.indexed) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: card),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (final (i, card) in cards.indexed) ...[
                    if (i > 0) const SizedBox(height: 12),
                    card,
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Tap Owned or Park & Sale to drill into classified inventory.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: const Text('Cloud sync'),
              subtitle: Text(
                state.pendingSyncCount == 0
                    ? 'All changes saved locally. Firebase sync arrives in Phase 2.'
                    : '${state.pendingSyncCount} change(s) pending. Firebase sync arrives in Phase 2.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Add Vehicle'),
              subtitle: const Text(
                '2-step wizard with ownership classification',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.key_outlined),
              title: const Text('Test Drives'),
              subtitle: Text(
                state.activeTestDrives.isEmpty
                    ? 'Log vehicles out for test drives'
                    : '${state.activeTestDrives.length} active drive(s)',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const TestDrivesTab())),
            ),
          ),
          const SizedBox(height: 12),
          _settingsCard(context, state),
        ],
      ),
    );
  }

  void _openClassified(BuildContext context, OwnershipType type) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ClassifiedInventoryScreen(type: type)),
    );
  }

  Widget _settingsCard(BuildContext context, AppState state) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Admin phone (OTP recovery)'),
            subtitle: Text(
              state.settings.adminPhone ?? 'Not set — required for PIN reset',
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editPhone(context, state),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Salesman name'),
            subtitle: Text(state.settings.salesmanName),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editText(
              context,
              state,
              title: 'Salesman name',
              initial: state.settings.salesmanName,
              onSave: (v) => state.settings.setSalesmanName(v),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Showroom name'),
            subtitle: Text(state.settings.showroomName),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editText(
              context,
              state,
              title: 'Showroom name',
              initial: state.settings.showroomName,
              onSave: (v) => state.settings.setShowroomName(v),
            ),
          ),
        ],
      ),
    );
  }

  void _editPhone(BuildContext context, AppState state) {
    final controller = TextEditingController(text: state.settings.adminPhone);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Admin phone number'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone',
            prefixIcon: Icon(Icons.phone),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!isPhoneValid(controller.text)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Enter a valid phone number.')),
                );
                return;
              }
              state.settings.setAdminPhone(controller.text.trim());
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editText(
    BuildContext context,
    AppState state, {
    required String title,
    required String initial,
    required Future<void> Function(String) onSave,
  }) {
    final controller = TextEditingController(text: initial);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) onSave(value);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(
                '$value',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
