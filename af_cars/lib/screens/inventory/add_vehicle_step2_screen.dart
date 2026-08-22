import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/ids.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/photo_picker_grid.dart';

/// Step 2 of 2: photo upload grid (max 10) and save.
class AddVehicleStep2Screen extends StatefulWidget {
  const AddVehicleStep2Screen({super.key, required this.draft});

  final Map<String, dynamic> draft;

  @override
  State<AddVehicleStep2Screen> createState() => _AddVehicleStep2ScreenState();
}

class _AddVehicleStep2ScreenState extends State<AddVehicleStep2Screen> {
  List<String> _photos = [];

  void _save() {
    final draft = widget.draft;
    final vehicle = VehicleModel(
      id: generateId('veh'),
      make: draft['brand'] as String? ?? 'Unknown',
      model: draft['model'] as String? ?? '',
      year: draft['year'] as int? ?? DateTime.now().year,
      fuelType: draft['fuelType'] as FuelType? ?? FuelType.petrol,
      transmission:
          draft['transmission'] as Transmission? ?? Transmission.manual,
      kmDriven: draft['kmDriven'] as int? ?? 0,
      price: draft['price'] as double? ?? 0,
      status: draft['status'] as VehicleStatus? ?? VehicleStatus.available,
      ownershipType:
          draft['ownershipType'] as OwnershipType? ??
              OwnershipType.dealershipOwned,
      photos: _photos,
      showroomLocation: draft['showroomLocation'] as String? ?? '',
      regNumber: draft['regNumber'] as String? ?? '',
      notes: draft['notes'] as String? ?? '',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${vehicle.title} added to inventory.')),
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final title =
        '${draft['year']} ${draft['brand']} ${draft['model']}'.trim();
    final price = draft['price'];

    return Scaffold(
      appBar: AppBar(title: const Text('Add Photos')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              const _StepProgress(),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        price == null
                            ? 'Price not set'
                            : '₹ ${_formatPrice(price)}',
                        style: TextStyle(
                          color: AppColors.of(context).primaryHover,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Upload up to 10 photos. The first photo becomes '
                        'the cover image.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: PhotoPickerGrid(
                    photos: _photos,
                    onChanged: (photos) => setState(() => _photos = photos),
                    maxPhotos: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.of(context).card,
          border: Border(
            top: BorderSide(color: AppColors.of(context).border),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Save Vehicle'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(dynamic price) {
    final value = double.tryParse('$price') ?? 0;
    final lakh = value / 100000;
    if (lakh >= 1) {
      return '${lakh.toStringAsFixed(lakh == lakh.roundToDouble() ? 0 : 2)} Lakh';
    }
    return value.toStringAsFixed(0);
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Step 2 of 2',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  'Photos',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: 1,
                minHeight: 6,
                backgroundColor: colors.border,
                color: colors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
