import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/vehicle.dart';
import '../../state/app_state.dart';
import '../../widgets/status_badge.dart';

class TestDriveLogOutScreen extends StatefulWidget {
  const TestDriveLogOutScreen({super.key, this.vehicle});

  final Vehicle? vehicle;

  @override
  State<TestDriveLogOutScreen> createState() => _TestDriveLogOutScreenState();
}

class _TestDriveLogOutScreenState extends State<TestDriveLogOutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mileageController = TextEditingController();
  String? _salesman;
  Vehicle? _vehicle;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _salesman = context.read<AppState>().settings.salesmanName;
  }

  @override
  void dispose() {
    _mileageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Test Drive — Log Out')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Select Vehicle',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 8),
          if (_vehicle == null)
            OutlinedButton.icon(
              onPressed: () => _pickVehicle(state),
              icon: const Icon(Icons.directions_car_outlined),
              label: const Text('Choose Available Vehicle'),
            )
          else
            _VehiclePreviewCard(
              vehicle: _vehicle!,
              onReplace: () => _pickVehicle(state),
            ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _mileageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Mileage Out (Odometer Reading)',
                    suffixText: 'km',
                    prefixIcon: Icon(Icons.speed),
                  ),
                  validator: (v) {
                    final value = int.tryParse(v ?? '');
                    if (value == null || value < 0) {
                      return 'Enter a valid odometer reading.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _salesman,
                  decoration: const InputDecoration(
                    labelText: 'Assign Salesman',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: state.settings.salesmen
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (s) => setState(() => _salesman = s),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Select a salesman' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.info_outline,
                  size: 15, color: AppColors.of(context).textSecondary),
              const SizedBox(width: 6),
              Text(
                'Time Out will be recorded automatically.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: AppColors.of(context).textSecondary),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.of(context).card,
          border: Border(top: BorderSide(color: AppColors.of(context).border)),
        ),
        child: SafeArea(
          top: false,
          child: FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: const Icon(Icons.logout),
            label: Text(_saving
                ? 'Starting…'
                : 'Log Out (Start Test Drive)'),
          ),
        ),
      ),
    );
  }

  void _pickVehicle(AppState state) {
    final available = state.vehicles
        .where((v) => v.status == VehicleStatus.available)
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No available vehicles to drive.')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Choose a vehicle',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            ...available.map(
              (vehicle) => ListTile(
                leading: const Icon(Icons.directions_car),
                title: Text(vehicle.title),
                subtitle: Text(
                  '${vehicle.fuelType.label} • ${formatPrice(vehicle.price)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  setState(() => _vehicle = vehicle);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_vehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a vehicle first.')),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final ok = state.startTestDrive(
      vehicleId: _vehicle!.id,
      mileageOut: int.parse(_mileageController.text),
      salesmanName: _salesman ?? 'Salesman',
    );
    await state.settings.setSalesmanName(_salesman ?? 'Salesman');
    final salesmen = state.settings.salesmen;
    if (_salesman != null && !salesmen.contains(_salesman)) {
      await state.settings.setSalesmen([...salesmen, _salesman!]);
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${_vehicle!.title} is on test drive.'
              : 'Could not start the test drive. Vehicle may not be available.',
        ),
      ),
    );
  }
}

class _VehiclePreviewCard extends StatelessWidget {
  const _VehiclePreviewCard({required this.vehicle, required this.onReplace});

  final Vehicle vehicle;
  final VoidCallback onReplace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _thumb(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  if (vehicle.registration.isNotEmpty)
                    Text(
                      vehicle.registration,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.of(context).textSecondary,
                          fontWeight: FontWeight.w700),
                    ),
                  const SizedBox(height: 6),
                  StatusBadge(status: vehicle.status),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Change vehicle',
              onPressed: onReplace,
              icon: Icon(Icons.swap_horiz,
                  color: AppColors.of(context).textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb() {
    if (vehicle.photos.isEmpty) {
      return Container(
        width: 84,
        height: 64,
        color: const Color(0xFFEFF1F5),
        child: const Icon(Icons.directions_car,
            color: Color(0xFF9AA3B2), size: 28),
      );
    }
    return Image.file(
      File(vehicle.photos.first),
      width: 84,
      height: 64,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: 84,
        height: 64,
        color: const Color(0xFFEFF1F5),
        child: const Icon(Icons.directions_car,
            color: Color(0xFF9AA3B2), size: 28),
      ),
    );
  }
}
