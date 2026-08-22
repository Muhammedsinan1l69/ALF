import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'auth/admin_pin_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'inventory/inventory_screen.dart';
import 'leads/leads_screen.dart';
import 'test_drives/test_drives_screen.dart';

/// App shell with bottom navigation (Dashboard, Inventory, Leads, Test Drive)
/// and a drawer menu opened from the fifth destination.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  void _selectTab(int index) => setState(() => _index = index);

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _handleAction(String action) {
    Navigator.of(context).pop();
    switch (action) {
      case 'reports':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const _ComingSoonScreen(title: 'Reports'),
          ),
        );
      case 'settings':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const _ComingSoonScreen(title: 'Settings'),
          ),
        );
      case 'admin':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AdminPinScreen()),
        );
      case 'logout':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logged out (mock session).')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      DashboardScreen(
        onOpenInventory: () => _selectTab(1),
        onOpenLeads: () => _selectTab(2),
        onOpenTestDrives: () => _selectTab(3),
      ),
      const InventoryScreen(),
      const LeadsScreen(),
      const TestDrivesScreen(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: AppDrawer(
        currentIndex: _index,
        onTabSelected: (index) {
          Navigator.of(context).pop();
          _selectTab(index);
        },
        onActionSelected: _handleAction,
      ),
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          if (index == 4) {
            _openDrawer();
            return;
          }
          _selectTab(index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Leads',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Test Drive',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            selectedIcon: Icon(Icons.menu),
            label: 'Menu',
          ),
        ],
      ),
    );
  }
}

class _ComingSoonScreen extends StatelessWidget {
  const _ComingSoonScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.construction,
              size: 56,
              color: AppColors.of(context).primary,
            ),
            const SizedBox(height: 14),
            Text(
              '$title is coming soon',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'This screen is part of the next release.',
              style: TextStyle(color: AppColors.of(context).textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
