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
import 'add_vehicle_screen.dart';
import 'vehicle_detail_screen.dart';

enum _PriceRange { under5, fiveTo10, tenTo15, fifteenTo25, above25 }

extension on _PriceRange {
  String get label => switch (this) {
    _PriceRange.under5 => 'Under ₹5L',
    _PriceRange.fiveTo10 => '₹5–10L',
    _PriceRange.tenTo15 => '₹10–15L',
    _PriceRange.fifteenTo25 => '₹15–25L',
    _PriceRange.above25 => '₹25L+',
  };

  bool contains(double price) {
    final lakh = price / 100000;
    return switch (this) {
      _PriceRange.under5 => lakh < 5,
      _PriceRange.fiveTo10 => lakh >= 5 && lakh < 10,
      _PriceRange.tenTo15 => lakh >= 10 && lakh < 15,
      _PriceRange.fifteenTo25 => lakh >= 15 && lakh < 25,
      _PriceRange.above25 => lakh >= 25,
    };
  }
}

enum _SortOption { newest, priceLow, priceHigh, yearNew, yearOld, kmLow }

extension on _SortOption {
  String get label => switch (this) {
    _SortOption.newest => 'Latest Added',
    _SortOption.priceLow => 'Price: Low to High',
    _SortOption.priceHigh => 'Price: High to Low',
    _SortOption.yearNew => 'Year: Newest',
    _SortOption.yearOld => 'Year: Oldest',
    _SortOption.kmLow => 'Km: Lowest',
  };
}

enum _InventorySection { inventory, sold }

/// Vehicle section of the app.
///
/// - **Inventory** section: Available, On Test Drive and Booked vehicles
///   (booked cars stay in the normal inventory list).
/// - **Sold** section: vehicles the user marks as Sold move here.
class InventoryTab extends StatefulWidget {
  const InventoryTab({super.key});

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab> {
  final TextEditingController _searchController = TextEditingController();
  String? _brand;
  String? _model;
  int? _year;
  FuelType? _fuel;
  _PriceRange? _price;
  VehicleStatus? _status;
  _SortOption _sort = _SortOption.newest;
  _InventorySection _section = _InventorySection.inventory;
  bool _gridView = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectStatus(VehicleStatus? status) {
    setState(() {
      _status = status;
      _section = status == VehicleStatus.sold
          ? _InventorySection.sold
          : _InventorySection.inventory;
    });
  }

  void _selectSection(_InventorySection section) {
    setState(() {
      _section = section;
      _status = section == _InventorySection.sold ? VehicleStatus.sold : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final vehicles = _filter(state);
    final sold = state.vehicles
        .where((v) => v.status == VehicleStatus.sold)
        .toList();
    final inventoryCount = state.totalVehicles - sold.length;
    final brands = state.vehicles.map((v) => v.brand).toSet().toList()..sort();
    final models =
        state.vehicles
            .where((v) => _brand == null || v.brand == _brand)
            .map((v) => v.model)
            .toSet()
            .toList()
          ..sort();
    final years = state.vehicles.map((v) => v.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      body: Column(
        children: [
          _InventoryHeader(
            onAdd: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by Brand, Model, Year…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          _SectionToggle(
            section: _section,
            inventoryCount: inventoryCount,
            soldCount: sold.length,
            onChanged: _selectSection,
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 640) {
                return Column(
                  children: [
                    _KpiStrip(
                      state: state,
                      activeStatus: _status,
                      onSelect: _selectStatus,
                    ),
                    SizedBox(
                      height: 58,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        children: _filterPills(brands, models, years),
                      ),
                    ),
                  ],
                );
              }
              // On phones the status chips and filters share one aligned
              // horizontal row so nothing looks misaligned or gets clipped.
              return SizedBox(
                height: 64,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  children: [
                    ..._mobileStatusChips(state),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: VerticalDivider(
                        width: 1,
                        thickness: 1,
                        indent: 8,
                        endIndent: 8,
                      ),
                    ),
                    ..._filterPills(brands, models, years),
                  ],
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final title = Text(
                  _section == _InventorySection.sold
                      ? 'Sold Vehicles'
                      : 'Inventory',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                );
                final count = vehicles.isEmpty
                    ? null
                    : Text(
                        '${vehicles.length} '
                        'vehicle${vehicles.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.of(context).textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                final controls = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SortMenu(
                      sort: _sort,
                      onChanged: (value) => setState(() => _sort = value),
                    ),
                    const SizedBox(width: 8),
                    _ViewSwitch(
                      gridView: _gridView,
                      onChanged: (value) => setState(() => _gridView = value),
                    ),
                  ],
                );
                if (constraints.maxWidth < 640) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: title),
                          ?count,
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(children: [const Spacer(), controls]),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: title),
                    if (count != null) ...[count, const SizedBox(width: 10)],
                    controls,
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: vehicles.isEmpty
                ? _EmptyInventory(
                    onClear: () => setState(() {
                      _searchController.clear();
                      _brand = null;
                      _model = null;
                      _year = null;
                      _fuel = null;
                      _price = null;
                      _status = null;
                      _section = _InventorySection.inventory;
                    }),
                  )
                : _VehicleGroups(
                    vehicles: vehicles,
                    gridView: _gridView,
                    adminUnlocked: state.adminUnlocked,
                    soldSection: _section == _InventorySection.sold,
                    onTapVehicle: (vehicle) => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            VehicleDetailScreen(vehicleId: vehicle.id),
                      ),
                    ),
                    onShare: (vehicle) =>
                        _shareWhatsApp(context, state, vehicle),
                    onStatus: (vehicle, status) =>
                        _changeStatus(context, vehicle, status),
                    onDelete: (vehicle) =>
                        _confirmDelete(context, state, vehicle),
                    onEdit: (vehicle) => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            AddVehicleScreen(initialVehicle: vehicle),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _pill<T>(
    String label,
    T? selected,
    List<(T, String)> options, {
    required ValueChanged<T?> onChanged,
  }) {
    final active = selected != null;
    final labelText = selected == null
        ? label
        : options.firstWhere((o) => o.$1 == selected).$2;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: DropdownMenu<T>(
        width: 140,
        initialSelection: selected,
        enableFilter: true,
        requestFocusOnTap: false,
        leadingIcon: Icon(
          Icons.arrow_drop_down,
          size: 20,
          color: active
              ? AppColors.of(context).primaryHover
              : AppColors.of(context).textSecondary,
        ),
        label: Text(
          labelText,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active
                ? AppColors.of(context).primaryHover
                : AppColors.of(context).textPrimary,
          ),
        ),
        dropdownMenuEntries: options
            .map((o) => DropdownMenuEntry(value: o.$1, label: o.$2))
            .toList(),
        onSelected: onChanged,
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          filled: true,
          fillColor: active
              ? AppColors.of(context).primaryLight
              : AppColors.of(context).card,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: active
                  ? AppColors.of(context).primary
                  : AppColors.of(context).border,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: active
                  ? AppColors.of(context).primary
                  : AppColors.of(context).border,
            ),
          ),
        ),
        textStyle: const TextStyle(fontSize: 13),
      ),
    );
  }

  List<Widget> _filterPills(List<String> brands, List<String> models,
      List<int> years) {
    return [
      _pill(
        'Brand',
        _brand,
        [for (final b in brands) (b, b)],
        onChanged: (v) => setState(() {
          _brand = v;
          _model = null;
        }),
      ),
      _pill('Model', _model, [
        for (final m in models) (m, m),
      ], onChanged: (v) => setState(() => _model = v)),
      _pill('Year', _year, [
        for (final y in years) (y, '$y'),
      ], onChanged: (v) => setState(() => _year = v)),
      _pill('Fuel', _fuel, [
        for (final f in FuelType.values) (f, f.label),
      ], onChanged: (v) => setState(() => _fuel = v)),
      _pill('Price', _price, [
        for (final p in _PriceRange.values) (p, p.label),
      ], onChanged: (v) => setState(() => _price = v)),
      _morePill(),
    ];
  }

  List<Widget> _mobileStatusChips(AppState state) {
    final colors = AppColors.of(context);
    final items = <_Kpi>[
      _Kpi(
        label: 'Available',
        count: state.availableCount,
        color: colors.badgeGreenText,
        status: VehicleStatus.available,
      ),
      _Kpi(
        label: 'On Test Drive',
        count: state.onTestDriveCount,
        color: colors.badgeOrangeText,
        status: VehicleStatus.onTestDrive,
      ),
      _Kpi(
        label: 'Booked',
        count: state.bookedCount,
        color: colors.badgeBlueText,
        status: VehicleStatus.booked,
      ),
      _Kpi(
        label: 'Sold',
        count: state.soldCount,
        color: colors.badgeRedText,
        status: VehicleStatus.sold,
      ),
    ];
    return [
      for (final kpi in items)
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _KpiChip(
            kpi: kpi,
            active: _status == kpi.status,
            onTap: () => _selectStatus(_status == kpi.status ? null : kpi.status),
          ),
        ),
    ];
  }

  Widget _morePill() {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: DropdownMenu<String>(
        width: 150,
        requestFocusOnTap: false,
        leadingIcon: Icon(
          Icons.tune,
          size: 18,
          color: AppColors.of(context).textSecondary,
        ),
        label: const Text('More'),
        dropdownMenuEntries: const [
          DropdownMenuEntry(value: 'status_all', label: 'All statuses'),
          DropdownMenuEntry(value: 'status_available', label: 'Available only'),
          DropdownMenuEntry(
            value: 'status_on_test',
            label: 'On Test Drive only',
          ),
          DropdownMenuEntry(value: 'status_booked', label: 'Booked only'),
          DropdownMenuEntry(value: 'status_sold', label: 'Sold only'),
          DropdownMenuEntry(value: 'sort_newest', label: 'Sort: Newest'),
          DropdownMenuEntry(value: 'sort_price_low', label: 'Sort: Price ↑'),
          DropdownMenuEntry(value: 'sort_price_high', label: 'Sort: Price ↓'),
          DropdownMenuEntry(value: 'sort_year', label: 'Sort: Year'),
          DropdownMenuEntry(value: 'clear', label: 'Clear filters'),
        ],
        onSelected: (value) {
          if (value == null) return;
          setState(() {
            switch (value) {
              case 'status_all':
                _status = null;
              case 'status_available':
                _selectStatus(VehicleStatus.available);
              case 'status_on_test':
                _selectStatus(VehicleStatus.onTestDrive);
              case 'status_booked':
                _selectStatus(VehicleStatus.booked);
              case 'status_sold':
                _selectStatus(VehicleStatus.sold);
              case 'sort_newest':
                _sort = _SortOption.newest;
              case 'sort_price_low':
                _sort = _SortOption.priceLow;
              case 'sort_price_high':
                _sort = _SortOption.priceHigh;
              case 'sort_year':
                _sort = _SortOption.yearNew;
              case 'clear':
                _brand = null;
                _model = null;
                _year = null;
                _fuel = null;
                _price = null;
                _status = null;
                _sort = _SortOption.newest;
                _searchController.clear();
                _section = _InventorySection.inventory;
            }
          });
        },
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          filled: true,
          fillColor: AppColors.of(context).card,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.of(context).border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.of(context).border),
          ),
        ),
      ),
    );
  }

  List<Vehicle> _filter(AppState state) {
    final query = _searchController.text.trim().toLowerCase();
    final list = state.vehicles.where((v) {
      if (_section == _InventorySection.sold) {
        if (v.status != VehicleStatus.sold) return false;
      } else if (_status != null) {
        if (v.status != _status) return false;
      } else {
        if (v.status == VehicleStatus.sold) return false;
      }
      if (_brand != null && v.brand != _brand) return false;
      if (_model != null && v.model != _model) return false;
      if (_year != null && v.year != _year) return false;
      if (_fuel != null && v.fuelType != _fuel) return false;
      if (_price != null && !_price!.contains(v.price)) return false;
      if (query.isNotEmpty) {
        final haystack =
            '${v.brand} ${v.model} ${v.year} ${v.fuelType.label} '
                    '${v.transmission.label} ${v.registration}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case _SortOption.newest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _SortOption.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case _SortOption.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case _SortOption.yearNew:
        list.sort((a, b) => b.year.compareTo(a.year));
      case _SortOption.yearOld:
        list.sort((a, b) => a.year.compareTo(b.year));
      case _SortOption.kmLow:
        list.sort((a, b) => a.odometerKm.compareTo(b.odometerKm));
    }
    return list;
  }

  Future<void> _shareWhatsApp(
    BuildContext context,
    AppState state,
    Vehicle vehicle,
  ) async {
    final phoneController = TextEditingController();
    final phone = await showDialog<String>(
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
            onPressed: () =>
                Navigator.of(dialogContext).pop(phoneController.text),
            child: const Text('Share'),
          ),
        ],
      ),
    );
    phoneController.dispose();
    if (phone == null || phone.trim().isEmpty || !context.mounted) return;
    if (!isPhoneValid(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid phone number.')),
      );
      return;
    }
    final ok = await WhatsAppService.shareVehicle(
      phone,
      vehicle,
      showroomName: state.settings.showroomName,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp is not available.')),
      );
    }
  }

  Future<void> _changeStatus(
    BuildContext context,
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
    if (!context.mounted) return;
    context.read<AppState>().setVehicleStatus(vehicle.id, status);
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
    if (confirmed == true) state.deleteVehicle(vehicle.id);
  }
}

class _InventoryHeader extends StatelessWidget {
  const _InventoryHeader({required this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.navy,
            colors.navy.withValues(alpha: 0.86),
            colors.primary.withValues(alpha: 0.72),
          ],
          stops: const [0, 0.55, 1],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.directions_car,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inventory',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Live stock, bookings and sold vehicles',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          if (onAdd != null)
            FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colors.navy,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'Add Vehicle',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionToggle extends StatelessWidget {
  const _SectionToggle({
    required this.section,
    required this.inventoryCount,
    required this.soldCount,
    required this.onChanged,
  });

  final _InventorySection section;
  final int inventoryCount;
  final int soldCount;
  final ValueChanged<_InventorySection> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _Segment(
                label: 'Inventory',
                count: inventoryCount,
                icon: Icons.inventory_2_outlined,
                active: section == _InventorySection.inventory,
                onTap: () => onChanged(_InventorySection.inventory),
              ),
            ),
            Expanded(
              child: _Segment(
                label: 'Sold',
                count: soldCount,
                icon: Icons.sell_outlined,
                active: section == _InventorySection.sold,
                onTap: () => onChanged(_InventorySection.sold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.count,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: active ? colors.card : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 170;
            return Padding(
              padding: EdgeInsets.symmetric(vertical: compact ? 8 : 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!compact) ...[
                    Icon(
                      icon,
                      size: 17,
                      color:
                          active ? colors.primaryHover : colors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 12.5 : 13.5,
                        fontWeight:
                            active ? FontWeight.w800 : FontWeight.w600,
                        color:
                            active ? colors.primaryHover : colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: active ? colors.primaryLight : colors.background,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: active
                            ? colors.primaryHover
                            : colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _KpiStrip extends StatelessWidget {
  const _KpiStrip({
    required this.state,
    required this.activeStatus,
    required this.onSelect,
  });

  final AppState state;
  final VehicleStatus? activeStatus;
  final ValueChanged<VehicleStatus?> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final items = <_Kpi>[
      _Kpi(
        label: 'Available',
        count: state.availableCount,
        color: colors.badgeGreenText,
        status: VehicleStatus.available,
      ),
      _Kpi(
        label: 'On Test Drive',
        count: state.onTestDriveCount,
        color: colors.badgeOrangeText,
        status: VehicleStatus.onTestDrive,
      ),
      _Kpi(
        label: 'Booked',
        count: state.bookedCount,
        color: colors.badgeBlueText,
        status: VehicleStatus.booked,
      ),
      _Kpi(
        label: 'Sold',
        count: state.soldCount,
        color: colors.badgeRedText,
        status: VehicleStatus.sold,
      ),
    ];
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          for (final kpi in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _KpiChip(
                kpi: kpi,
                active: activeStatus == kpi.status,
                onTap: () =>
                    onSelect(activeStatus == kpi.status ? null : kpi.status),
              ),
            ),
        ],
      ),
    );
  }
}

class _Kpi {
  const _Kpi({
    required this.label,
    required this.count,
    required this.color,
    required this.status,
  });

  final String label;
  final int count;
  final Color color;
  final VehicleStatus status;
}

class _KpiChip extends StatelessWidget {
  const _KpiChip({
    required this.kpi,
    required this.active,
    required this.onTap,
  });

  final _Kpi kpi;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: active ? colors.primaryLight : colors.card,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? colors.primary : colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: kpi.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                kpi.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? colors.primaryHover : colors.textPrimary,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '${kpi.count}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: kpi.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VehicleGroups extends StatelessWidget {
  const _VehicleGroups({
    required this.vehicles,
    required this.gridView,
    required this.adminUnlocked,
    required this.soldSection,
    required this.onTapVehicle,
    required this.onShare,
    required this.onStatus,
    required this.onDelete,
    required this.onEdit,
  });

  final List<Vehicle> vehicles;
  final bool gridView;
  final bool adminUnlocked;
  final bool soldSection;
  final ValueChanged<Vehicle> onTapVehicle;
  final ValueChanged<Vehicle> onShare;
  final void Function(Vehicle, VehicleStatus) onStatus;
  final ValueChanged<Vehicle> onDelete;
  final ValueChanged<Vehicle> onEdit;

  List<(VehicleStatus, String, List<Vehicle>)> get _groups {
    if (soldSection) {
      return [(VehicleStatus.sold, 'Sold', vehicles)];
    }
    return [
      for (final status in [
        VehicleStatus.available,
        VehicleStatus.onTestDrive,
        VehicleStatus.booked,
      ])
        (
          status,
          status.label,
          vehicles.where((v) => v.status == status).toList(),
        ),
    ].where((g) => g.$3.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Give the grid a little more room on phones (and when admin
        // quick-actions are visible) so cards never overflow while scrolling.
        final narrow = constraints.maxWidth < 640;
        final adminExtra = adminUnlocked ? 42.0 : 0.0;
        final mainAxisExtent = (narrow ? 318.0 : 356.0) + adminExtra;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          child: CustomScrollView(
            slivers: [
              for (final (status, label, groupVehicles) in _groups) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 8),
                    child: Row(
                      children: [
                        _GroupIcon(status: status),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.background,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            '${groupVehicles.length}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (gridView)
                  SliverGrid(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: narrow ? 280 : 380,
                      mainAxisExtent: mainAxisExtent,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _VehicleCard(
                        vehicle: groupVehicles[index],
                        grid: true,
                        adminUnlocked: adminUnlocked,
                        onTap: () => onTapVehicle(groupVehicles[index]),
                        onShare: () => onShare(groupVehicles[index]),
                        onStatus: (s) => onStatus(groupVehicles[index], s),
                        onDelete: () => onDelete(groupVehicles[index]),
                        onEdit: () => onEdit(groupVehicles[index]),
                      ),
                      childCount: groupVehicles.length,
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _VehicleCard(
                          vehicle: groupVehicles[index],
                          grid: false,
                          adminUnlocked: adminUnlocked,
                          onTap: () => onTapVehicle(groupVehicles[index]),
                          onShare: () => onShare(groupVehicles[index]),
                          onStatus: (s) => onStatus(groupVehicles[index], s),
                          onDelete: () => onDelete(groupVehicles[index]),
                          onEdit: () => onEdit(groupVehicles[index]),
                        ),
                      ),
                      childCount: groupVehicles.length,
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _GroupIcon extends StatelessWidget {
  const _GroupIcon({required this.status});

  final VehicleStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (bg, fg, icon) = switch (status) {
      VehicleStatus.available => (
        colors.badgeGreenBg,
        colors.badgeGreenText,
        Icons.check_circle_outline,
      ),
      VehicleStatus.onTestDrive => (
        colors.badgeOrangeBg,
        colors.badgeOrangeText,
        Icons.route_outlined,
      ),
      VehicleStatus.booked => (
        colors.badgeBlueBg,
        colors.badgeBlueText,
        Icons.event_available_outlined,
      ),
      VehicleStatus.sold => (
        colors.badgeRedBg,
        colors.badgeRedText,
        Icons.sell_outlined,
      ),
    };
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: fg),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.grid,
    required this.adminUnlocked,
    required this.onTap,
    required this.onShare,
    required this.onStatus,
    required this.onDelete,
    required this.onEdit,
  });

  final Vehicle vehicle;
  final bool grid;
  final bool adminUnlocked;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final ValueChanged<VehicleStatus> onStatus;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final sold = vehicle.status == VehicleStatus.sold;
    final photo = vehicle.photos.firstOrNull;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: grid
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _gridPhoto(context, photo, sold)),
                  _gridInfo(context, theme, colors),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _listPhoto(context, photo, sold),
                  const SizedBox(width: 12),
                  Expanded(child: _listInfo(context, theme, colors)),
                ],
              ),
      ),
    );
  }

  Widget _gridPhoto(BuildContext context, String? photo, bool sold) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: SizedBox.expand(
            child: photo == null
                ? _PhotoPlaceholder()
                : Image.file(
                    File(photo),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _PhotoPlaceholder(),
                  ),
          ),
        ),
        Positioned(top: 8, left: 8, child: StatusBadge(status: vehicle.status)),
        Positioned(
          top: 6,
          right: 6,
          child: Row(
            children: [
              _PhotoAction(
                tooltip: 'Share on WhatsApp',
                onPressed: onShare,
                child: const WhatsAppIcon(size: 16),
              ),
              const SizedBox(width: 6),
              Material(
                color: Colors.white.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: PopupMenuButton<String>(
                  tooltip: 'Vehicle actions',
                  onSelected: (value) => _handleMenuAction(value),
                  itemBuilder: (_) => _vehicleMenuItems(context),
                  icon: const Icon(
                    Icons.more_vert,
                    size: 18,
                    color: Colors.black54,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (sold)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.30),
              alignment: Alignment.center,
              child: const Text(
                'SOLD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _listPhoto(BuildContext context, String? photo, bool sold) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 104,
            height: 80,
            child: photo == null
                ? _PhotoPlaceholder()
                : Image.file(
                    File(photo),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _PhotoPlaceholder(),
                  ),
          ),
        ),
        if (sold)
          Positioned.fill(
            child: Container(
              alignment: Alignment.center,
              color: Colors.black.withValues(alpha: 0.30),
              child: const Text(
                'SOLD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _gridInfo(BuildContext context, ThemeData theme, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vehicle.brand.isEmpty ? vehicle.name : vehicle.brand,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                vehicle.model.isNotEmpty
                    ? vehicle.model
                    : 'Model not set',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: vehicle.model.isNotEmpty
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: vehicle.model.isNotEmpty
                      ? colors.primaryHover
                      : colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _SpecChip(
                Icons.calendar_today_outlined,
                '${vehicle.year}',
              ),
              _SpecChip(
                Icons.local_gas_station_outlined,
                vehicle.fuelType.label,
              ),
              _SpecChip(Icons.settings_outlined, vehicle.transmission.label),
              _SpecChip(Icons.speed_outlined, formatKm(vehicle.odometerKm)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  formatPrice(vehicle.price),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.primaryHover,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (vehicle.registration.isNotEmpty)
                Flexible(
                  child: Text(
                    vehicle.registration,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          if (adminUnlocked) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Mark as:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                _StatusQuickAction(
                  tooltip: 'Mark Available',
                  color: colors.badgeGreenText,
                  icon: Icons.check_circle_outline,
                  active: vehicle.status == VehicleStatus.available,
                  onTap: () => onStatus(VehicleStatus.available),
                ),
                const SizedBox(width: 6),
                _StatusQuickAction(
                  tooltip: 'Mark Booked',
                  color: colors.badgeBlueText,
                  icon: Icons.event_available_outlined,
                  active: vehicle.status == VehicleStatus.booked,
                  onTap: () => onStatus(VehicleStatus.booked),
                ),
                const SizedBox(width: 6),
                _StatusQuickAction(
                  tooltip: 'Mark Sold',
                  color: colors.badgeRedText,
                  icon: Icons.sell_outlined,
                  active: vehicle.status == VehicleStatus.sold,
                  onTap: () => onStatus(VehicleStatus.sold),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _listInfo(BuildContext context, ThemeData theme, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.brand.isEmpty ? vehicle.name : vehicle.brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      vehicle.model.isNotEmpty
                          ? vehicle.model
                          : 'Model not set',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: vehicle.model.isNotEmpty
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: vehicle.model.isNotEmpty
                            ? colors.primaryHover
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: vehicle.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${vehicle.year} • ${vehicle.fuelType.label} • '
            '${vehicle.transmission.label} • ${formatKm(vehicle.odometerKm)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatPrice(vehicle.price),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primaryHover,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _WhatsAppButton(onPressed: onShare),
              const SizedBox(width: 2),
              _VehicleMenu(
                adminUnlocked: adminUnlocked,
                onStatus: onStatus,
                onDelete: onDelete,
                onEdit: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String value) {
    switch (value) {
      case 'available':
        onStatus(VehicleStatus.available);
      case 'booked':
        onStatus(VehicleStatus.booked);
      case 'sold':
        onStatus(VehicleStatus.sold);
      case 'edit':
        onEdit();
      case 'delete':
        onDelete();
    }
  }

  List<PopupMenuEntry<String>> _vehicleMenuItems(BuildContext context) {
    final colors = AppColors.of(context);
    if (!adminUnlocked) {
      return [
        PopupMenuItem(
          value: 'edit',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.edit_outlined, size: 20),
            title: const Text('Edit Vehicle'),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          enabled: false,
          child: const Text(
            'Admin unlock required to change status / delete',
          ),
        ),
      ];
    }
    return [
      PopupMenuItem(
        value: 'available',
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(
            Icons.check_circle_outline,
            color: colors.badgeGreenText,
            size: 20,
          ),
          title: const Text('Mark Available'),
        ),
      ),
      PopupMenuItem(
        value: 'booked',
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(
            Icons.event_available_outlined,
            color: colors.badgeBlueText,
            size: 20,
          ),
          title: const Text('Mark Booked'),
        ),
      ),
      PopupMenuItem(
        value: 'sold',
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(
            Icons.sell_outlined,
            color: colors.badgeRedText,
            size: 20,
          ),
          title: const Text('Mark Sold'),
        ),
      ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: 'edit',
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: const Icon(Icons.edit_outlined, size: 20),
          title: const Text('Edit Vehicle'),
        ),
      ),
      PopupMenuItem(
        value: 'delete',
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(
            Icons.delete_outline,
            color: colors.badgeRedText,
            size: 20,
          ),
          title: Text('Delete', style: TextStyle(color: colors.badgeRedText)),
        ),
      ),
    ];
  }
}

class _SpecChip extends StatelessWidget {
  const _SpecChip(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: colors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PhotoAction extends StatelessWidget {
  const _PhotoAction({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(width: 32, height: 32, child: Center(child: child)),
        ),
      ),
    );
  }
}

class _StatusQuickAction extends StatelessWidget {
  const _StatusQuickAction({
    required this.tooltip,
    required this.color,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String tooltip;
  final Color color;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.14) : colors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? color : colors.border,
              width: active ? 1.4 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? color : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _WhatsAppButton extends StatelessWidget {
  const _WhatsAppButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return IconButton(
      tooltip: 'Share on WhatsApp',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: colors.badgeGreenBg,
        minimumSize: const Size(34, 34),
        padding: EdgeInsets.zero,
      ),
      icon: const WhatsAppIcon(size: 18),
    );
  }
}

class _VehicleMenu extends StatelessWidget {
  const _VehicleMenu({
    required this.adminUnlocked,
    required this.onStatus,
    required this.onDelete,
    required this.onEdit,
  });

  final bool adminUnlocked;
  final ValueChanged<VehicleStatus> onStatus;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Vehicle actions',
      onSelected: (value) {
        switch (value) {
          case 'available':
            onStatus(VehicleStatus.available);
          case 'booked':
            onStatus(VehicleStatus.booked);
          case 'sold':
            onStatus(VehicleStatus.sold);
          case 'edit':
            onEdit();
          case 'delete':
            onDelete();
        }
      },
      itemBuilder: (_) => [
        if (adminUnlocked) ...[
          PopupMenuItem(
            value: 'available',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                Icons.check_circle_outline,
                color: colors.badgeGreenText,
                size: 20,
              ),
              title: const Text('Mark Available'),
            ),
          ),
          PopupMenuItem(
            value: 'booked',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                Icons.event_available_outlined,
                color: colors.badgeBlueText,
                size: 20,
              ),
              title: const Text('Mark Booked'),
            ),
          ),
          PopupMenuItem(
            value: 'sold',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                Icons.sell_outlined,
                color: colors.badgeRedText,
                size: 20,
              ),
              title: const Text('Mark Sold'),
            ),
          ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'edit',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.edit_outlined, size: 20),
              title: const Text('Edit Vehicle'),
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                Icons.delete_outline,
                color: colors.badgeRedText,
                size: 20,
              ),
              title: Text(
                'Delete',
                style: TextStyle(color: colors.badgeRedText),
              ),
            ),
          ),
        ] else ...[
          PopupMenuItem(
            value: 'edit',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.edit_outlined, size: 20),
              title: const Text('Edit Vehicle'),
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(
            enabled: false,
            child: Text('Admin unlock required to change status / delete'),
          ),
        ],
      ],
      icon: const Icon(Icons.more_vert, size: 20),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      color: colors.primaryLight,
      alignment: Alignment.center,
      child: Icon(
        Icons.directions_car,
        size: 30,
        color: colors.primary.withValues(alpha: 0.45),
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.sort, required this.onChanged});

  final _SortOption sort;
  final ValueChanged<_SortOption> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return PopupMenuButton<_SortOption>(
      tooltip: 'Sort vehicles',
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final option in _SortOption.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                Icon(
                  sort == option ? Icons.check : null,
                  size: 18,
                  color: colors.primaryHover,
                ),
                const SizedBox(width: 8),
                Text(option.label),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_vert, size: 15, color: colors.textSecondary),
            const SizedBox(width: 5),
            Text(
              sort.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 17, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.gridView, required this.onChanged});

  final bool gridView;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ViewIcon(
            icon: Icons.grid_view,
            active: gridView,
            onTap: () => onChanged(true),
          ),
          _ViewIcon(
            icon: Icons.view_list,
            active: !gridView,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _ViewIcon extends StatelessWidget {
  const _ViewIcon({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        height: 32,
        decoration: BoxDecoration(
          color: active ? colors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 17,
          color: active ? colors.primaryHover : colors.textSecondary,
        ),
      ),
    );
  }
}

class _EmptyInventory extends StatelessWidget {
  const _EmptyInventory({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.directions_car_outlined,
      title: 'No vehicles found',
      subtitle: 'Try clearing the search or filters.',
      action: OutlinedButton(
        onPressed: onClear,
        child: const Text('Clear filters'),
      ),
    );
  }
}
