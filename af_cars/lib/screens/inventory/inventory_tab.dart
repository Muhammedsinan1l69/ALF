import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/vehicle.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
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

enum _SortOption { newest, priceLow, priceHigh, yearNew }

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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final vehicles = _filter(state);
    final brands = state.vehicles.map((v) => v.brand).toSet().toList()..sort();
    final models = state.vehicles
        .where((v) => _brand == null || v.brand == _brand)
        .map((v) => v.model)
        .toSet()
        .toList()
      ..sort();
    final years = state.vehicles.map((v) => v.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          if (state.adminUnlocked)
            IconButton(
              tooltip: 'Add Vehicle',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddVehicleScreen()),
              ),
              icon: Icon(Icons.add_circle_outline,
                  color: AppColors.of(context).primaryHover),
            ),
        ],
      ),
      body: Column(
        children: [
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
          SizedBox(
            height: 58,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                _pill('Brand', _brand, [
                  for (final b in brands) (b, b),
                ], onChanged: (v) => setState(() {
                  _brand = v;
                  _model = null;
                })),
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
              ],
            ),
          ),
          Expanded(
            child: vehicles.isEmpty
                ? const EmptyState(
                    icon: Icons.directions_car,
                    title: 'No vehicles found',
                    subtitle: 'Try clearing filters or add your first vehicle.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: vehicles.length,
                    itemBuilder: (context, index) {
                      final vehicle = vehicles[index];
                      return Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: _InventoryCard(
                            vehicle: vehicle,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => VehicleDetailScreen(
                                    vehicleId: vehicle.id),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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
          color: active ? AppColors.of(context).primaryHover : AppColors.of(context).textSecondary,
        ),
        label: Text(
          labelText,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? AppColors.of(context).primaryHover : AppColors.of(context).textPrimary,
          ),
        ),
        dropdownMenuEntries: options
            .map((o) => DropdownMenuEntry(value: o.$1, label: o.$2))
            .toList(),
        onSelected: onChanged,
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          filled: true,
          fillColor: active ? AppColors.of(context).primaryLight : AppColors.of(context).card,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: active ? AppColors.of(context).primary : AppColors.of(context).border,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: active ? AppColors.of(context).primary : AppColors.of(context).border,
            ),
          ),
        ),
        textStyle: const TextStyle(fontSize: 13),
      ),
    );
  }

  Widget _morePill() {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: DropdownMenu<String>(
        width: 140,
        requestFocusOnTap: false,
        leadingIcon: Icon(
          Icons.tune,
          size: 18,
          color: AppColors.of(context).textSecondary,
        ),
        label: const Text('More'),
        dropdownMenuEntries: const [
          DropdownMenuEntry(value: 'status_all', label: 'All statuses'),
          DropdownMenuEntry(
              value: 'status_available', label: 'Available only'),
          DropdownMenuEntry(
              value: 'status_on_test', label: 'On Test Drive only'),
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
                _status = VehicleStatus.available;
              case 'status_on_test':
                _status = VehicleStatus.onTestDrive;
              case 'status_booked':
                _status = VehicleStatus.booked;
              case 'status_sold':
                _status = VehicleStatus.sold;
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
            }
          });
        },
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          filled: true,
          fillColor: AppColors.of(context).card,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
      if (_brand != null && v.brand != _brand) return false;
      if (_model != null && v.model != _model) return false;
      if (_year != null && v.year != _year) return false;
      if (_fuel != null && v.fuelType != _fuel) return false;
      if (_price != null && !_price!.contains(v.price)) return false;
      if (_status != null && v.status != _status) return false;
      if (query.isNotEmpty) {
        final haystack = '${v.brand} ${v.model} ${v.year} '
            '${v.fuelType.label} ${v.transmission.label}'.toLowerCase();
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
    }
    return list;
  }
}

class _InventoryCard extends StatelessWidget {
  const _InventoryCard({required this.vehicle, required this.onTap});

  final Vehicle vehicle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${vehicle.brand} ${vehicle.model}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusBadge(status: vehicle.status),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${vehicle.year} • ${vehicle.fuelType.label} • '
                      '${vehicle.transmission.label}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.of(context).textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatPrice(vehicle.price),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.of(context).primaryHover,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.of(context).textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb() {
    if (vehicle.photos.isEmpty) {
      return Container(
        width: 92,
        height: 72,
        color: const Color(0xFFEFF1F5),
        child: const Icon(Icons.directions_car,
            color: Color(0xFF9AA3B2), size: 30),
      );
    }
    return Image.file(
      File(vehicle.photos.first),
      width: 92,
      height: 72,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: 92,
        height: 72,
        color: const Color(0xFFEFF1F5),
        child: const Icon(Icons.directions_car,
            color: Color(0xFF9AA3B2), size: 30),
      ),
    );
  }
}
