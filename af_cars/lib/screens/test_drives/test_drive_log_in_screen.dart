import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/test_drive.dart';
import '../../state/app_state.dart';
import '../../widgets/status_badge.dart';
import '../../data/models/vehicle.dart';

class TestDriveLogInScreen extends StatefulWidget {
  const TestDriveLogInScreen({super.key, required this.entry});

  final TestDrive entry;

  @override
  State<TestDriveLogInScreen> createState() => _TestDriveLogInScreenState();
}

class _TestDriveLogInScreenState extends State<TestDriveLogInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mileageController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _mileageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final vehicle = state.vehicleById(widget.entry.vehicleId);
    final theme = Theme.of(context);
    final mileageIn = int.tryParse(_mileageController.text);
    final totalDriven = mileageIn == null
        ? null
        : mileageIn >= widget.entry.mileageOut
            ? mileageIn - widget.entry.mileageOut
            : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Test Drive — Log In')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (vehicle != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _thumb(vehicle),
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
                          const StatusBadge(status: VehicleStatus.onTestDrive),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Card(
              child: ListTile(
                leading: const Icon(Icons.directions_car),
                title: Text(widget.entry.vehicleTitle),
                subtitle: const Text('Vehicle removed from inventory'),
              ),
            ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _mileageController,
              keyboardType: TextInputType.number,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Mileage In (Odometer Reading)',
                suffixText: 'km',
                prefixIcon: Icon(Icons.speed),
              ),
              validator: (v) {
                final value = int.tryParse(v ?? '');
                if (value == null || value < widget.entry.mileageOut) {
                  return 'Must be at least ${widget.entry.mileageOut} km.';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _statRow('Time Out',
                      formatDateTime(widget.entry.timeOut)),
                  const Divider(height: 18),
                  _statRow('Mileage Out',
                      '${widget.entry.mileageOut} km'),
                  const Divider(height: 18),
                  _statRow(
                    'Total Driven',
                    totalDriven == null
                        ? '—'
                        : formatKm(totalDriven),
                    highlight: totalDriven != null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.info_outline,
                  size: 15, color: AppColors.of(context).textSecondary),
              const SizedBox(width: 6),
              Text(
                'Time In will be recorded automatically.',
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
            icon: const Icon(Icons.login),
            label: Text(_saving ? 'Completing…' : 'Log In (End Test Drive)'),
          ),
        ),
      ),
    );
  }

  Widget _statRow(String label, String value, {bool highlight = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
                color: AppColors.of(context).textSecondary, fontSize: 13),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: highlight ? AppColors.of(context).primaryHover : AppColors.of(context).textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _thumb(Vehicle vehicle) {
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final ok = state.completeTestDrive(
      widget.entry.id,
      int.parse(_mileageController.text),
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    navigator.pop();
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${widget.entry.vehicleTitle} returned. '
            '${int.parse(_mileageController.text) - widget.entry.mileageOut} km driven.',
          ),
        ),
      );
    }
  }
}
