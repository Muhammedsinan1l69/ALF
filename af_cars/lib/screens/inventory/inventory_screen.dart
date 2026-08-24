import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../mock/seed_data.dart';
import '../../models/vehicle_model.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/filter_menu_chip.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/vehicle_card_view.dart';
import 'add_vehicle_step1_screen.dart';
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

enum _StatusFilter { available, onTestDrive, booked, sold, soldBooked }

extension on _StatusFilter {
  String get label => switch (this) {
        _StatusFilter.available => 'Available',
        _StatusFilter.onTestDrive => 'On Test Drive',
        _StatusFilter.booked => 'Booked',
        _StatusFilter.sold => 'Sold',
        _StatusFilter.soldBooked => 'Sold & Booked',
      };

  bool matches(VehicleModel vehicle) => switch (this) {
        _StatusFilter.available =>
          vehicle.status == VehicleStatus.available,
        _StatusFilter.onTestDrive =>
          vehicle.status == VehicleStatus.onTestDrive,
        _StatusFilter.booked => vehicle.status == VehicleStatus.booked,
        _StatusFilter.sold => vehicle.status == VehicleStatus.sold,
        _StatusFilter.soldBooked =>
          vehicle.status == VehicleStatus.sold ||
              vehicle.status == VehicleStatus.booked,
      };
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const int _pageSize = 12;

  late final List<VehicleModel> _vehicles = List.of(MockSeedData.vehicles);
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _favorites = {};

  String? _brand;
  String? _model;
  int? _year;
  FuelType? _fuel;
  _PriceRange? _price;
  _StatusFilter? _status;
  _SortOption _sort = _SortOption.newest;
  bool _gridView = true;
  int _currentPage = 1;

  int get _totalPages =>
      (MockSeedData.totalVehicles / _pageSize).ceil().clamp(1, 99).toInt();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VehicleModel> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    final result = _vehicles.where((v) {
      final matchesQuery = query.isEmpty ||
          v.title.toLowerCase().contains(query) ||
          v.make.toLowerCase().contains(query) ||
          v.model.toLowerCase().contains(query) ||
          '$v.year'.contains(query) ||
          v.regNumber.toLowerCase().contains(query) ||
          v.showroomLocation.toLowerCase().contains(query);
      final matchesBrand = _brand == null || v.make == _brand;
      final matchesModel = _model == null || v.model == _model;
      final matchesYear = _year == null || v.year == _year;
      final matchesFuel = _fuel == null || v.fuelType == _fuel;
      final matchesPrice = _price == null || _price!.contains(v.price);
      final matchesStatus = _status == null || _status!.matches(v);
      return matchesQuery &&
          matchesBrand &&
          matchesModel &&
          matchesYear &&
          matchesFuel &&
          matchesPrice &&
          matchesStatus;
    }).toList();

    result.sort((a, b) {
      return switch (_sort) {
        _SortOption.newest => _vehicles
            .indexOf(b)
            .compareTo(_vehicles.indexOf(a)),
        _SortOption.priceLow => a.price.compareTo(b.price),
        _SortOption.priceHigh => b.price.compareTo(a.price),
        _SortOption.yearNew => b.year.compareTo(a.year),
        _SortOption.yearOld => a.year.compareTo(b.year),
        _SortOption.kmLow => a.kmDriven.compareTo(b.kmDriven),
      };
    });
    return result;
  }

  void _resetPage() => _currentPage = 1;

  void _handleMenu(VehicleModel vehicle, String action) {
    switch (action) {
      case 'details':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VehicleDetailScreen(
              vehicleId: vehicle.id,
            ),
          ),
        );
      case 'mark_sold':
        setState(() {
          final index = _vehicles.indexWhere((v) => v.id == vehicle.id);
          if (index != -1) {
            _vehicles[index] =
                vehicle.copyWith(status: VehicleStatus.sold);
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${vehicle.title} marked as Sold.')),
        );
      case 'mark_booked':
        setState(() {
          final index = _vehicles.indexWhere((v) => v.id == vehicle.id);
          if (index != -1) {
            _vehicles[index] =
                vehicle.copyWith(status: VehicleStatus.booked);
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${vehicle.title} marked as Booked.')),
        );
      case 'whatsapp':
        _shareWhatsApp(context, vehicle);
      case 'delete':
        _confirmDelete(vehicle);
      case 'edit':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Edit flow is coming soon.')),
        );
    }
  }

  Future<void> _confirmDelete(VehicleModel vehicle) async {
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
    if (confirmed == true && mounted) {
      setState(() => _vehicles.removeWhere((v) => v.id == vehicle.id));
    }
  }

  Future<void> _shareWhatsApp(
    BuildContext context,
    VehicleModel vehicle,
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
    final uri = WhatsAppService.shareUri(phone, _vehicleMessage(vehicle));
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp is not available.')),
        );
      }
    }
  }

  String _vehicleMessage(VehicleModel vehicle) {
    return [
      '*${vehicle.title}*',
      '',
      'Price: ${vehicle.formattedPrice}',
      'Fuel: ${vehicle.fuelType.label}  •  '
          'Transmission: ${vehicle.transmission.label}',
      'Odometer: ${vehicle.formattedKm}',
      'Location: ${vehicle.showroomLocation}',
      '',
      'Message us to schedule a test drive or get more details!',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final filtered = _filtered;
    final pageStart = (_currentPage - 1) * _pageSize;
    final pageItems = filtered.skip(pageStart).take(_pageSize).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SalesmanHeader(colors: colors),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(_resetPage),
                    decoration: InputDecoration(
                      hintText: 'Search by Brand, Model, Year...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(_resetPage);
                              },
                            ),
                    ),
                  ),
                ),
                _buildFilterRow(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Vehicles ${MockSeedData.totalVehicles}',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            if (filtered.length != _vehicles.length)
                              Text(
                                'Showing ${filtered.length} of '
                                '${_vehicles.length}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _SortMenu(
                        sort: _sort,
                        onChanged: (value) => setState(() {
                          _sort = value;
                          _resetPage();
                        }),
                      ),
                      const SizedBox(width: 8),
                      _ViewSwitch(
                        gridView: _gridView,
                        onChanged: (value) =>
                            setState(() => _gridView = value),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: pageItems.isEmpty
                      ? _EmptyInventory(onClear: () {
                          setState(() {
                            _searchController.clear();
                            _brand = null;
                            _model = null;
                            _year = null;
                            _fuel = null;
                            _price = null;
                            _status = null;
                            _resetPage();
                          });
                        })
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            if (_gridView) {
                              final wide = constraints.maxWidth >= 900;
                              return GridView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                    16, 8, 16, 90),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: wide ? 4 : 2,
                                  mainAxisExtent: wide ? 285 : 228,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: pageItems.length,
                                itemBuilder: (context, index) {
                                  final vehicle = pageItems[index];
                                  return VehicleCardView(
                                    vehicle: vehicle,
                                    isFavorite:
                                        _favorites.contains(vehicle.id),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => VehicleDetailScreen(
                                          vehicleId: vehicle.id,
                                        ),
                                      ),
                                    ),
                                    onMenuSelected: (action) =>
                                        _handleMenu(vehicle, action),
                                    onFavoriteChanged: (favorite) =>
                                        setState(() {
                                      if (favorite) {
                                        _favorites.add(vehicle.id);
                                      } else {
                                        _favorites.remove(vehicle.id);
                                      }
                                    }),
                                  );
                                },
                              );
                            }
                            return ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                  16, 8, 16, 90),
                              itemCount: pageItems.length,
                              itemBuilder: (context, index) {
                                final vehicle = pageItems[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                          maxWidth: 820),
                                      child: VehicleListTile(
                                        vehicle: vehicle,
                                        isFavorite:
                                            _favorites.contains(vehicle.id),
                                        onTap: () =>
                                            Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                VehicleDetailScreen(
                                              vehicleId: vehicle.id,
                                            ),
                                          ),
                                        ),
                                        onMenuSelected: (action) =>
                                            _handleMenu(vehicle, action),
                                        onFavoriteChanged: (favorite) =>
                                            setState(() {
                                          if (favorite) {
                                            _favorites.add(vehicle.id);
                                          } else {
                                            _favorites.remove(vehicle.id);
                                          }
                                        }),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: colors.card,
                    border: Border(
                      top: BorderSide(color: colors.border),
                    ),
                  ),
                  child: PaginationBar(
                    currentPage: _currentPage,
                    totalPages: _totalPages,
                    onPageChanged: (page) =>
                        setState(() => _currentPage = page),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const AddVehicleStep1Screen(),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Vehicle'),
      ),
    );
  }

  Widget _buildFilterRow() {
    final brands = _vehicles.map((v) => v.make).toSet().toList()..sort();
    final models = _vehicles
        .where((v) => _brand == null || v.make == _brand)
        .map((v) => v.model)
        .toSet()
        .toList()
      ..sort();
    final years = _vehicles.map((v) => v.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          FilterMenuChip<String>(
            label: 'Brand',
            icon: Icons.branding_watermark_outlined,
            selected: _brand,
            options: [for (final b in brands) (b, b)],
            onSelected: (value) => setState(() {
              _brand = value;
              _model = null;
              _resetPage();
            }),
          ),
          const SizedBox(width: 8),
          FilterMenuChip<String>(
            label: 'Model',
            icon: Icons.directions_car_outlined,
            selected: _model,
            options: [for (final m in models) (m, m)],
            onSelected: (value) => setState(() {
              _model = value;
              _resetPage();
            }),
          ),
          const SizedBox(width: 8),
          FilterMenuChip<int>(
            label: 'Year',
            icon: Icons.calendar_today_outlined,
            selected: _year,
            options: [for (final y in years) (y, '$y')],
            onSelected: (value) => setState(() {
              _year = value;
              _resetPage();
            }),
          ),
          const SizedBox(width: 8),
          FilterMenuChip<FuelType>(
            label: 'Fuel',
            icon: Icons.local_gas_station_outlined,
            selected: _fuel,
            options: [
              for (final f in FuelType.values) (f, f.label),
            ],
            onSelected: (value) => setState(() {
              _fuel = value;
              _resetPage();
            }),
          ),
          const SizedBox(width: 8),
          FilterMenuChip<_PriceRange>(
            label: 'Price',
            icon: Icons.currency_rupee,
            selected: _price,
            options: [
              for (final p in _PriceRange.values) (p, p.label),
            ],
            onSelected: (value) => setState(() {
              _price = value;
              _resetPage();
            }),
          ),
          const SizedBox(width: 8),
          FilterMenuChip<_StatusFilter>(
            label: 'More',
            icon: Icons.tune,
            selected: _status,
            options: [
              for (final s in _StatusFilter.values) (s, s.label),
            ],
            onSelected: (value) => setState(() {
              _status = value;
              _resetPage();
            }),
          ),
        ],
      ),
    );
  }
}

class _SalesmanHeader extends StatelessWidget {
  const _SalesmanHeader({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.primaryGold,
            foregroundColor: Colors.white,
            child: Text(
              'AS',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alex Salesman',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  'Salesman • ALF Cars Kakkanad',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.border),
                ),
                child: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () {},
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.notifications_outlined,
                    size: 20,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48),
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.card, width: 1.5),
                  ),
                  child: const Text(
                    '3',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_vert, size: 16, color: colors.textSecondary),
            const SizedBox(width: 6),
            Text(
              'Sort by: ${sort.label}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: colors.textSecondary),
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
        width: 36,
        height: 34,
        decoration: BoxDecoration(
          color: active ? colors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 18,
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
    final colors = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.directions_car_outlined,
            size: 52,
            color: colors.textSecondary.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 12),
          Text(
            'No vehicles found',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Try clearing the search or filters.',
            style: TextStyle(color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onClear, child: const Text('Clear filters')),
        ],
      ),
    );
  }
}
