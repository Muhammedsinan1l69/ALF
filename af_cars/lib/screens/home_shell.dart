import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../state/app_state.dart';
import 'admin/admin_dashboard_screen.dart';
import 'admin/admin_pin_screen.dart';
import 'alerts_screen.dart';
import 'dashboard_tab.dart';
import 'inventory/inventory_tab.dart';
import 'leads/leads_tab.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _selectTab(int index) => setState(() => _index = index);

  void _logout() {
    final state = context.read<AppState>();
    if (state.adminUnlocked) state.lockAdmin();
    setState(() => _index = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out. Admin mode locked.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final alertCount = state.matchAlerts.length;
    final screens = <Widget>[
      DashboardTab(onNavigate: _selectTab),
      const InventoryTab(),
      const LeadsTab(),
      const AlertsScreen(),
      const ReportsScreen(),
      const SettingsScreen(),
      state.adminUnlocked
          ? const AdminDashboardScreen()
          : const AdminPinScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return Scaffold(
            body: Row(
              children: [
                _Sidebar(
                  index: _index,
                  alertCount: alertCount,
                  onSelect: _selectTab,
                  onLogout: _logout,
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(
                  child: IndexedStack(index: _index, children: screens),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          body: IndexedStack(index: _index, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index <= 2 ? _index : 3,
            onDestinationSelected: (i) =>
                setState(() => _index = i == 3 ? 6 : i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Home',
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
                icon: Icon(Icons.lock_outline),
                selectedIcon: Icon(Icons.admin_panel_settings),
                label: 'Admin',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.index,
    required this.alertCount,
    required this.onSelect,
    required this.onLogout,
  });

  final int index;
  final int alertCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  static const _navItems = <(IconData, String)>[
    (Icons.dashboard_outlined, 'Dashboard'),
    (Icons.directions_car_outlined, 'Inventory'),
    (Icons.people_outline, 'Leads'),
    (Icons.notifications_outlined, 'Alerts'),
    (Icons.bar_chart_outlined, 'Reports'),
    (Icons.settings_outlined, 'Settings'),
    (Icons.admin_panel_settings_outlined, 'Admin'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 240,
      color: AppColors.of(context).card,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/logo.jpg',
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 38,
                        height: 38,
                        color: AppColors.of(context).primary,
                        alignment: Alignment.center,
                        child: const Text(
                          'AF',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AF CARS',
                        style: TextStyle(
                          color: AppColors.of(context).textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        'Dealership Management',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.of(context).textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                children: List.generate(_navItems.length, (i) {
                  final (icon, label) = _navItems[i];
                  final active = index == i;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: active ? AppColors.of(context).primaryLight : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => onSelect(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 11),
                          child: Row(
                            children: [
                              Icon(
                                icon,
                                size: 20,
                                color: active
                                    ? AppColors.of(context).primaryHover
                                    : AppColors.of(context).textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: active
                                        ? AppColors.of(context).primaryHover
                                        : AppColors.of(context).textPrimary,
                                  ),
                                ),
                              ),
                              if (i == 3 && alertCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.of(context).primary,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$alertCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onLogout,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    child: Row(
                      children: [
                        Icon(Icons.logout,
                            size: 20, color: AppColors.of(context).textSecondary),
                        SizedBox(width: 12),
                        Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.of(context).textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
