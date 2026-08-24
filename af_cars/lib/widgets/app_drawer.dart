import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Navigation drawer used by [MainShellScreen].
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onActionSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final ValueChanged<String> onActionSelected;

  static const List<(IconData, String, int)> _tabs = [
    (Icons.dashboard_outlined, 'Dashboard', 0),
    (Icons.directions_car_outlined, 'Inventory', 1),
    (Icons.people_outline, 'Leads', 2),
    (Icons.route_outlined, 'Test Drives', 3),
  ];

  static const List<(IconData, String, String)> _actions = [
    (Icons.bar_chart_outlined, 'Reports', 'reports'),
    (Icons.settings_outlined, 'Settings', 'settings'),
    (Icons.admin_panel_settings_outlined, 'Admin PIN', 'admin'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Drawer(
      backgroundColor: colors.card,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/logo.jpg',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 40,
                        height: 40,
                        color: colors.primary,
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
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ALF CARS',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        'Dealership Management',
                        style: TextStyle(
                          color: colors.textSecondary,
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
                children: [
                  for (final (icon, label, index) in _tabs)
                    _DrawerItem(
                      icon: icon,
                      label: label,
                      selected: currentIndex == index,
                      onTap: () => onTabSelected(index),
                    ),
                  const Divider(),
                  for (final (icon, label, action) in _actions)
                    _DrawerItem(
                      icon: icon,
                      label: label,
                      onTap: () => onActionSelected(action),
                    ),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(10),
              child: _DrawerItem(
                icon: Icons.logout,
                label: 'Logout',
                onTap: () => onActionSelected('logout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? colors.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? colors.primaryHover : colors.textSecondary,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? colors.primaryHover : colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
