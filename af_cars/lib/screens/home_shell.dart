import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../services/whatsapp_service.dart';
import '../state/app_state.dart';
import '../widgets/whatsapp_icon.dart';
import '../widgets/whatsapp_share_sheet.dart';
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
  String? _shownPopupKey;

  void _selectTab(int index) => setState(() => _index = index);

  void _logout() {
    final state = context.read<AppState>();
    if (state.adminUnlocked) state.lockAdmin();
    setState(() => _index = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out. Admin mode locked.')),
    );
  }

  /// Opens the overflow menu used by phones and tablets so Alerts, Reports,
  /// Settings and Admin stay reachable without a desktop sidebar.
  void _openMoreSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'More',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            _MoreSheetTile(
              icon: Icons.notifications_outlined,
              label: 'Alerts',
              badge: state.matchAlerts.length,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _selectTab(3);
              },
            ),
            _MoreSheetTile(
              icon: Icons.bar_chart_outlined,
              label: 'Reports',
              onTap: () {
                Navigator.of(sheetContext).pop();
                _selectTab(4);
              },
            ),
            _MoreSheetTile(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: () {
                Navigator.of(sheetContext).pop();
                _selectTab(5);
              },
            ),
            _MoreSheetTile(
              icon: Icons.admin_panel_settings_outlined,
              label: 'Admin',
              onTap: () {
                Navigator.of(sheetContext).pop();
                _selectTab(6);
              },
            ),
            const Divider(height: 1),
            _MoreSheetTile(
              icon: Icons.logout,
              label: 'Logout',
              destructive: true,
              onTap: () {
                Navigator.of(sheetContext).pop();
                _logout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    _maybeShowMatchPopup(context, state);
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
            onDestinationSelected: (i) {
              if (i == 3) {
                _openMoreSheet(context, state);
                return;
              }
              setState(() => _index = i);
            },
            destinations: [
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
                icon: Badge(
                  isLabelVisible: alertCount > 0,
                  label: Text('$alertCount'),
                  child: const Icon(Icons.menu),
                ),
                selectedIcon: Badge(
                  isLabelVisible: alertCount > 0,
                  label: Text('$alertCount'),
                  child: const Icon(Icons.menu),
                ),
                label: 'More',
              ),
            ],
          ),
        );
      },
    );
  }

  /// Shows the persistent "New Match" popup when a freshly added vehicle
  /// matches an open lead. It cannot be swiped/backed out of - only the
  /// salesman's Minimise / WhatsApp action closes it.
  void _maybeShowMatchPopup(BuildContext context, AppState state) {
    final popup = state.pendingMatchPopup;
    if (popup == null) return;
    if (_shownPopupKey == popup.key) return;
    _shownPopupKey = popup.key;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: _MatchPopupDialog(
            alert: popup,
            onContact: () async {
              final vehicle = popup.vehicle;
              final photo = vehicle.photos.firstOrNull;
              final photoUrl = (photo?.startsWith('http') ?? false)
                  ? photo
                  : null;
              await showWhatsAppShareFlow(
                dialogContext,
                phone: popup.lead.phone,
                message: WhatsAppService.leadMessage(
                  popup.lead,
                  vehicle: vehicle,
                  showroomName:
                      context.read<AppState>().settings.showroomName,
                ),
                photoPath: photo,
                photoUrl: photoUrl,
                title:
                    'Contact ${popup.lead.customerName.isEmpty ? 'customer' : popup.lead.customerName}',
              );
            },
            onMinimise: () {
              Navigator.of(dialogContext).pop();
              state.dismissMatchPopup();
            },
          ),
        ),
      );
    });
  }
}

class _MoreSheetTile extends StatelessWidget {
  const _MoreSheetTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ListTile(
      leading: Icon(
        icon,
        color: destructive ? colors.badgeRedText : colors.textPrimary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: destructive ? colors.badgeRedText : colors.textPrimary,
        ),
      ),
      trailing: badge > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$badge',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          : null,
      onTap: onTap,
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

  static const _mainItems = <(IconData, IconData, String)>[
    (Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
    (Icons.directions_car_outlined, Icons.directions_car, 'Inventory'),
    (Icons.people_outline, Icons.people, 'Leads'),
  ];

  static const _insightItems = <(IconData, IconData, String)>[
    (Icons.notifications_outlined, Icons.notifications, 'Alerts'),
    (Icons.bar_chart_outlined, Icons.bar_chart, 'Reports'),
  ];

  static const _systemItems = <(IconData, IconData, String)>[
    (Icons.settings_outlined, Icons.settings, 'Settings'),
    (Icons.admin_panel_settings_outlined, Icons.admin_panel_settings, 'Admin'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: 240,
      color: colors.card,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
              child: _BrandPanel(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  const _SectionLabel('MAIN'),
                  for (final (i, item) in _mainItems.indexed)
                    _NavItem(
                      icon: item.$1,
                      activeIcon: item.$2,
                      label: item.$3,
                      active: index == i,
                      onTap: () => onSelect(i),
                    ),
                  const SizedBox(height: 12),
                  const _SectionLabel('INSIGHTS'),
                  for (final (i, item) in _insightItems.indexed)
                    _NavItem(
                      icon: item.$1,
                      activeIcon: item.$2,
                      label: item.$3,
                      active: index == i + 3,
                      alertCount: item.$3 == 'Alerts' ? alertCount : 0,
                      onTap: () => onSelect(i + 3),
                    ),
                  const SizedBox(height: 12),
                  const _SectionLabel('SYSTEM'),
                  for (final (i, item) in _systemItems.indexed)
                    _NavItem(
                      icon: item.$1,
                      activeIcon: item.$2,
                      label: item.$3,
                      active: index == i + 5,
                      onTap: () => onSelect(i + 5),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Material(
                color: colors.primaryLight,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onLogout,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout,
                          size: 20,
                          color: colors.primaryHover,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryHover,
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

class _MatchPopupDialog extends StatelessWidget {
  const _MatchPopupDialog({
    required this.alert,
    required this.onContact,
    required this.onMinimise,
  });

  final MatchAlert alert;
  final VoidCallback onContact;
  final VoidCallback onMinimise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final lead = alert.lead;
    return AlertDialog(
      icon: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: colors.primaryLight,
          shape: BoxShape.circle,
          border: Border.all(color: colors.primary, width: 1.5),
        ),
        child: Icon(
          Icons.notifications_active,
          color: colors.primary,
          size: 28,
        ),
      ),
      title: const Text(
        'New Vehicle Match!',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Contact ${lead.customerName.isEmpty ? 'the customer' : lead.customerName} right away - '
            'they enquired about a car that just arrived.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                _line(
                  context,
                  Icons.person_outline,
                  lead.customerName.isEmpty
                      ? 'Walk-in customer'
                      : lead.customerName,
                ),
                _line(
                  context,
                  Icons.directions_car_outlined,
                  alert.vehicle.title,
                ),
                if (lead.phone.isNotEmpty)
                  _line(context, Icons.phone_outlined, lead.phone),
                if (lead.vehicleOfInterest.isNotEmpty)
                  _line(context, Icons.flag_outlined, lead.vehicleOfInterest),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'This popup stays until you minimise it.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: onMinimise,
          icon: const Icon(Icons.remove_circle_outline, size: 18),
          label: const Text('Minimise'),
        ),
        FilledButton.icon(
          onPressed: onContact,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
          ),
          icon: const WhatsAppIcon(size: 18),
          label: const Text('Contact on WhatsApp'),
        ),
      ],
    );
  }

  Widget _line(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.of(context).textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.navy, colors.navy.withValues(alpha: 0.82)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/logo.jpg',
              width: 38,
              height: 38,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 38,
                height: 38,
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ALF CARS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.4,
                  ),
                ),
                Text(
                  'Dealership Management',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.of(context).textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.alertCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int alertCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active ? colors.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: active
                  ? Border.all(color: colors.primary.withValues(alpha: 0.25))
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  active ? activeIcon : icon,
                  size: 20,
                  color: active ? colors.primaryHover : colors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                      color: active ? colors.primaryHover : colors.textPrimary,
                    ),
                  ),
                ),
                if (alertCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary,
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
  }
}
