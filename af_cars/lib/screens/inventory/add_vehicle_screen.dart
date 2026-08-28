import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vehicle.dart';
import '../../services/photo_service.dart';
import '../../state/app_state.dart';
import '../../widgets/vehicle_photo.dart';

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key, this.initialVehicle});

  final Vehicle? initialVehicle;

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  static const List<String> _commonBrands = [
    'Hyundai',
    'Maruti Suzuki',
    'Tata',
    'Mahindra',
    'Toyota',
    'Honda',
    'Kia',
    'MG',
    'Skoda',
    'Volkswagen',
    'Renault',
    'Nissan',
    'Ford',
    'BMW',
    'Mercedes-Benz',
    'Audi',
    'Jeep',
    'Volvo',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _priceController;
  late final TextEditingController _odometerController;
  late final TextEditingController _conditionController;
  late final TextEditingController _showroomController;
  late final TextEditingController _registrationController;

  int _step = 0;
  int? _year;
  int _ownerCount = 1;
  FuelType _fuelType = FuelType.petrol;
  Transmission _transmission = Transmission.manual;
  OwnershipType _ownershipType = OwnershipType.owned;
  VehicleStatus _status = VehicleStatus.available;
  List<String> _photos = [];
  bool _publishing = false;
  final ImagePicker _picker = ImagePicker();

  bool get _isEdit => widget.initialVehicle != null;

  @override
  void initState() {
    super.initState();
    final v = widget.initialVehicle;
    _brandController = TextEditingController(text: v?.brand ?? '');
    _modelController = TextEditingController(text: v?.model ?? '');
    _priceController = TextEditingController(
      text: v == null ? '' : v.price.round().toString(),
    );
    _odometerController = TextEditingController(
      text: v == null ? '' : '${v.odometerKm}',
    );
    _conditionController = TextEditingController(text: v?.condition ?? '');
    _showroomController = TextEditingController(
      text: v?.showroomLocation ?? '',
    );
    _registrationController = TextEditingController(
      text: v?.registration ?? '',
    );
    _year = v?.year;
    _ownerCount = v?.ownerCount ?? 1;
    _fuelType = v?.fuelType ?? FuelType.petrol;
    _transmission = v?.transmission ?? Transmission.manual;
    _ownershipType = v?.ownershipType ?? OwnershipType.owned;
    _status = v?.status ?? VehicleStatus.available;
    _photos = [...?v?.photos];
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _priceController.dispose();
    _odometerController.dispose();
    _conditionController.dispose();
    _showroomController.dispose();
    _registrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Vehicle' : 'Add Vehicle')),
      body: Column(
        children: [
          _stepIndicator(),
          Expanded(
            child: IndexedStack(
              index: _step,
              children: [_buildSpecsStep(state), _buildPhotosStep()],
            ),
          ),
          _bottomBar(),
        ],
      ),
    );
  }

  Widget _stepIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Add Vehicle',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const Spacer(),
              Text(
                'Step ${_step + 1} of 2',
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _step == 0 ? 0.5 : 1.0,
              minHeight: 6,
              backgroundColor: const Color(0xFFE5E7EB),
              color: AppColors.of(context).primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecsStep(AppState state) {
    final year = DateTime.now().year;
    final years = List.generate(26, (i) => year - i);
    final stateBrands = state.vehicles
        .map((v) => v.brand)
        .where((b) => b.isNotEmpty)
        .toSet();
    final brandOptions = {...stateBrands, ..._commonBrands}.toList()..sort();
    final modelOptions =
        state.vehicles
            .where(
              (v) =>
                  v.brand.toLowerCase() ==
                  _brandController.text.trim().toLowerCase(),
            )
            .map((v) => v.model)
            .where((m) => m.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _brandController.text),
            optionsBuilder: (value) {
              final query = value.text.trim().toLowerCase();
              if (query.isEmpty) return brandOptions;
              return brandOptions
                  .where((b) => b.toLowerCase().contains(query))
                  .take(8);
            },
            onSelected: (brand) => _brandController.text = brand,
            fieldViewBuilder: (_, controller, focusNode, onFieldSubmitted) {
              return TextFormField(
                controller: controller,
                focusNode: focusNode,
                onChanged: (value) => _brandController.text = value,
                decoration: const InputDecoration(
                  labelText: 'Brand *',
                  prefixIcon: Icon(Icons.directions_car),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter brand' : null,
              );
            },
          ),
          const SizedBox(height: 12),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _modelController.text),
            optionsBuilder: (value) {
              final query = value.text.trim().toLowerCase();
              if (query.isEmpty) return modelOptions;
              return modelOptions.where((m) => m.toLowerCase().contains(query));
            },
            onSelected: (model) => _modelController.text = model,
            fieldViewBuilder: (_, controller, focusNode, onFieldSubmitted) {
              return TextFormField(
                controller: controller,
                focusNode: focusNode,
                onChanged: (value) => _modelController.text = value,
                decoration: const InputDecoration(
                  labelText: 'Model *',
                  prefixIcon: Icon(Icons.model_training),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter model' : null,
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _year,
                  decoration: const InputDecoration(
                    labelText: 'Year *',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  items: years
                      .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                      .toList(),
                  onChanged: (y) => setState(() => _year = y),
                  validator: (v) => v == null ? 'Select year' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _ownerCount,
                  decoration: const InputDecoration(
                    labelText: 'Owner Count',
                    prefixIcon: Icon(Icons.person),
                  ),
                  items: [1, 2, 3, 4, 5]
                      .map(
                        (o) => DropdownMenuItem(
                          value: o,
                          child: Text('$o Owner${o > 1 ? 's' : ''}'),
                        ),
                      )
                      .toList(),
                  onChanged: (o) => setState(() => _ownerCount = o ?? 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Price (₹) *',
              prefixIcon: Icon(Icons.currency_rupee),
            ),
            validator: (v) {
              final value = double.tryParse(v ?? '');
              if (value == null || value <= 0) return 'Enter a valid price.';
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _odometerController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Odometer (Mileage)',
              prefixIcon: Icon(Icons.speed),
            ),
            validator: (v) {
              final value = int.tryParse(v ?? '');
              if (value == null || value < 0) return 'Enter valid km.';
              return null;
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Fuel Type',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: FuelType.values
                .map(
                  (f) => ChoiceChip(
                    label: Text(f.label),
                    selected: _fuelType == f,
                    onSelected: (_) => setState(() => _fuelType = f),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Transmission',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: Transmission.values
                .map(
                  (t) => ChoiceChip(
                    label: Text(t.label),
                    selected: _transmission == t,
                    onSelected: (_) => setState(() => _transmission = t),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Vehicle Status',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in VehicleStatus.values)
                if (s != VehicleStatus.onTestDrive ||
                    _status == VehicleStatus.onTestDrive)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: _status == s,
                    onSelected: s == VehicleStatus.onTestDrive
                        ? null
                        : (_) => setState(() => _status = s),
                  ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Ownership Classification (Admin only)',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SegmentedButton<OwnershipType>(
            segments: const [
              ButtonSegment(
                value: OwnershipType.owned,
                label: Text('Dealership Owned'),
                icon: Icon(Icons.domain),
              ),
              ButtonSegment(
                value: OwnershipType.parkAndSale,
                label: Text('Park & Sale'),
                icon: Icon(Icons.handshake),
              ),
            ],
            selected: {_ownershipType},
            onSelectionChanged: (selection) =>
                setState(() => _ownershipType = selection.first),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _showroomController,
            decoration: const InputDecoration(
              labelText: 'Showroom Location',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _registrationController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Registration Number',
              hintText: 'e.g. DL 10 AB 1234',
              prefixIcon: Icon(Icons.confirmation_number_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _conditionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Condition & Notes',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.notes),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotosStep() {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Add Photos (Up to 10)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          'Capture directly or pick several photos from the gallery at once. '
          '${_photos.length}/10 added.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (var i = 0; i < _photos.length; i++) _photoTile(i),
            if (_photos.length < 10) _addPhotoTile(),
          ],
        ),
      ],
    );
  }

  Widget _photoTile(int index) {
    final path = _photos[index];
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: VehiclePhoto(
            path: path,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: () => setState(() => _photos.removeAt(index)),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
        Positioned(
          left: 6,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addPhotoTile() {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _pickPhotoSource,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.of(context).primary, width: 1.5),
          color: AppColors.of(context).primaryLight,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              color: AppColors.of(context).primaryHover,
            ),
            SizedBox(height: 6),
            Text(
              'Add Photo',
              style: TextStyle(
                color: AppColors.of(context).primaryHover,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take Photo'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery (multi-select)'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;
    if (source == ImageSource.camera) {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 85,
      );
      await _importAll([?file]);
      return;
    }
    final files = await _picker.pickMultiImage(
      maxWidth: 1600,
      imageQuality: 85,
    );
    await _importAll(files);
  }

  Widget _bottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.of(context).card,
        border: Border(top: BorderSide(color: AppColors.of(context).border)),
      ),
      child: Row(
        children: [
          if (_step == 1)
            TextButton(
              onPressed: () => setState(() => _step = 0),
              child: const Text('Back'),
            )
          else
            const SizedBox.shrink(),
          const Spacer(),
          if (_step == 0)
            FilledButton(
              onPressed: () {
                if (_formKey.currentState?.validate() ?? false) {
                  setState(() => _step = 1);
                }
              },
              child: const Text('Next'),
            )
          else
            FilledButton(
              onPressed: _publishing ? null : _publish,
              child: _publishing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Publish Vehicle'),
            ),
        ],
      ),
    );
  }

  Future<void> _importAll(List<XFile> files) async {
    if (files.isEmpty || _photos.length >= 10) return;
    final remaining = 10 - _photos.length;
    final imported = <String>[];
    for (final file in files.take(remaining)) {
      try {
        final path = await PhotoService.importPhoto(file, prefix: 'vehicle');
        imported.add(path);
      } catch (error) {
        // A single unreadable photo must never abort the whole batch, or the
        // vehicle would silently end up with no photos at all.
        debugPrint('[photos] Skipping unreadable photo: $error');
      }
    }
    if (!mounted || imported.isEmpty) return;
    setState(() => _photos.addAll(imported));
  }

  Future<void> _publish() async {
    setState(() => _publishing = true);
    final state = context.read<AppState>();
    final vehicle = Vehicle(
      id: widget.initialVehicle?.id,
      brand: _brandController.text.trim(),
      model: _modelController.text.trim(),
      year: _year ?? DateTime.now().year,
      price: double.parse(_priceController.text),
      odometerKm: int.parse(_odometerController.text),
      condition: _conditionController.text.trim(),
      showroomLocation: _showroomController.text.trim().isEmpty
          ? state.settings.showroomName
          : _showroomController.text.trim(),
      registration: _registrationController.text.trim().toUpperCase(),
      fuelType: _fuelType,
      transmission: _transmission,
      ownerCount: _ownerCount,
      ownershipType: _ownershipType,
      status: _status,
      photos: _photos,
      createdAt: widget.initialVehicle?.createdAt,
      isDirty: true,
    );

    if (_isEdit) {
      state.updateVehicle(vehicle);
    } else {
      state.addVehicle(vehicle);
    }
    if (mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? '${vehicle.title} updated.'
                : '${vehicle.title} added to inventory.',
          ),
        ),
      );
    }
  }
}
