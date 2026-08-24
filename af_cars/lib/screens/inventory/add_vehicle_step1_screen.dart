import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../mock/seed_data.dart';
import '../../models/vehicle_model.dart';
import 'add_vehicle_step2_screen.dart';

/// Step 1 of 2: vehicle identity, pricing, specs and ownership.
class AddVehicleStep1Screen extends StatefulWidget {
  const AddVehicleStep1Screen({super.key});

  @override
  State<AddVehicleStep1Screen> createState() => _AddVehicleStep1ScreenState();
}

class _AddVehicleStep1ScreenState extends State<AddVehicleStep1Screen> {
  static const List<String> _brands = [
    'Hyundai',
    'Maruti Suzuki',
    'Toyota',
    'Honda',
    'Mercedes-Benz',
    'Skoda',
    'Tata',
    'Mahindra',
    'Kia',
    'BMW',
    'Volkswagen',
    'Renault',
    'Ford',
    'Audi',
  ];

  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _odometerController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _regController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String? _brand;
  String? _model;
  int? _year;
  int _ownerCount = 1;
  FuelType _fuel = FuelType.petrol;
  Transmission _transmission = Transmission.manual;
  VehicleStatus _status = VehicleStatus.available;
  OwnershipType _ownership = OwnershipType.dealershipOwned;

  @override
  void dispose() {
    _priceController.dispose();
    _odometerController.dispose();
    _locationController.dispose();
    _regController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<String> get _models {
    final all = MockSeedData.vehicles.map((v) => v.model).toSet();
    if (_brand == null) {
      return all.toList()..sort();
    }
    return MockSeedData.vehicles
        .where((v) => v.make == _brand)
        .map((v) => v.model)
        .toSet()
        .toList()
      ..sort();
  }

  void _next() {
    final price = double.tryParse(_priceController.text.trim());
    if (_brand == null ||
        _model == null ||
        _year == null ||
        price == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill Brand, Model, Year and a valid Price to continue.',
          ),
        ),
      );
      return;
    }
    final draft = <String, dynamic>{
      'brand': _brand,
      'model': _model,
      'year': _year,
      'ownerCount': _ownerCount,
      'price': price,
      'kmDriven': int.tryParse(_odometerController.text.trim()) ?? 0,
      'fuelType': _fuel,
      'transmission': _transmission,
      'status': _status,
      'ownershipType': _ownership,
      'showroomLocation': _locationController.text.trim().isEmpty
          ? 'ALF Cars Kakkanad'
          : _locationController.text.trim(),
      'regNumber': _regController.text.trim().toUpperCase(),
      'notes': _notesController.text.trim(),
    };
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddVehicleStep2Screen(draft: draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currentYear = DateTime.now().year;
    final years = List.generate(21, (i) => currentYear - i);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Vehicle')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              _StepProgress(currentStep: 1, totalSteps: 2),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Vehicle Identification',
                icon: Icons.badge_outlined,
                child: Column(
                  children: [
                    _DropdownField(
                      label: 'Brand',
                      hint: 'Select brand',
                      icon: Icons.branding_watermark_outlined,
                      value: _brand,
                      entries: [
                        for (final brand in _brands)
                          DropdownMenuEntry(value: brand, label: brand),
                      ],
                      onSelected: (value) => setState(() {
                        _brand = value;
                        _model = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    _DropdownField(
                      key: ValueKey('model-field-$_brand'),
                      label: 'Model',
                      hint: 'Select model',
                      icon: Icons.directions_car_outlined,
                      value: _model,
                      entries: [
                        for (final model in _models)
                          DropdownMenuEntry(value: model, label: model),
                      ],
                      onSelected: (value) =>
                          setState(() => _model = value),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DropdownField(
                            label: 'Year',
                            hint: 'Year',
                            icon: Icons.calendar_today_outlined,
                            value: _year,
                            entries: [
                              for (final year in years)
                                DropdownMenuEntry(
                                  value: year,
                                  label: '$year',
                                ),
                            ],
                            onSelected: (value) =>
                                setState(() => _year = value),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _DropdownField(
                            label: 'Owner Count',
                            hint: '1',
                            icon: Icons.person_outline,
                            value: _ownerCount,
                            entries: [
                              for (var i = 1; i <= 5; i++)
                                DropdownMenuEntry(
                                  value: i,
                                  label: i == 1 ? '1 Owner' : '$i Owners',
                                ),
                            ],
                            onSelected: (value) => setState(
                              () => _ownerCount = value ?? 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Pricing & Details',
                icon: Icons.currency_rupee,
                child: Column(
                  children: [
                    TextField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Price',
                        hintText: 'e.g. 1250000',
                        prefixText: '₹ ',
                        prefixIcon: Icon(Icons.currency_rupee),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _odometerController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Odometer',
                        hintText: 'e.g. 25000',
                        suffixText: ' KM',
                        prefixIcon: Icon(Icons.speed),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Showroom Location',
                        hintText: 'e.g. ALF Cars Kakkanad',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _regController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Registration No',
                        hintText: 'e.g. KL 07 CD 4521',
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notesController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        hintText: 'Condition, service history, extras...',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Specifications',
                icon: Icons.settings_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PillGroup(
                      label: 'Fuel Type',
                      options: FuelType.values,
                      selected: _fuel,
                      labelOf: (f) => f.label,
                      onSelected: (f) => setState(() => _fuel = f),
                    ),
                    const SizedBox(height: 14),
                    _PillGroup(
                      label: 'Transmission',
                      options: Transmission.values,
                      selected: _transmission,
                      labelOf: (t) => t.label,
                      onSelected: (t) =>
                          setState(() => _transmission = t),
                    ),
                    const SizedBox(height: 14),
                    _PillGroup(
                      label: 'Vehicle Status',
                      options: VehicleStatus.values,
                      selected: _status,
                      labelOf: (s) => s.label,
                      onSelected: (s) => setState(() => _status = s),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Ownership',
                icon: Icons.handshake_outlined,
                child: SegmentedButton<OwnershipType>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: OwnershipType.dealershipOwned,
                      label: Text(
                        'Dealership Owned',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    ButtonSegment(
                      value: OwnershipType.parkAndSale,
                      label: Text(
                        'Park & Sale (Consignment)',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                  selected: {_ownership},
                  onSelectionChanged: (selection) =>
                      setState(() => _ownership = selection.first),
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    textStyle: WidgetStateProperty.all(
                      const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Photos will be added in the next step.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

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
                  'Step $currentStep of $totalSteps',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  currentStep == 1 ? 'Specs' : 'Photos',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: currentStep / totalSteps,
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: AppColors.of(context).primaryHover,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.value,
    required this.entries,
    required this.onSelected,
  });

  final String label;
  final String hint;
  final IconData icon;
  final T? value;
  final List<DropdownMenuEntry<T>> entries;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<T>(
      expandedInsets: EdgeInsets.zero,
      width: double.infinity,
      initialSelection: value,
      requestFocusOnTap: false,
      enableFilter: true,
      leadingIcon: Icon(icon, size: 20),
      label: Text(label),
      hintText: hint,
      dropdownMenuEntries: entries,
      onSelected: onSelected,
    );
  }
}

class _PillGroup<T> extends StatelessWidget {
  const _PillGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final String label;
  final List<T> options;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: colors.textSecondary, fontSize: 12.5),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              ChoiceChip(
                label: Text(labelOf(option)),
                selected: option == selected,
                onSelected: (_) => onSelected(option),
              ),
          ],
        ),
      ],
    );
  }
}
