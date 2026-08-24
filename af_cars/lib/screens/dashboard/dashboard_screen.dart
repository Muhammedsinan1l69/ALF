import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../mock/seed_data.dart';
import '../../models/lead_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/quick_action_button.dart';
import '../../widgets/recent_lead_tile.dart';
import '../../widgets/status_pill.dart';
import '../auth/admin_pin_screen.dart';
import '../inventory/add_vehicle_step1_screen.dart';
import '../inventory/vehicle_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    this.onOpenInventory,
    this.onOpenLeads,
    this.onOpenTestDrives,
  });

  final VoidCallback? onOpenInventory;
  final VoidCallback? onOpenLeads;
  final VoidCallback? onOpenTestDrives;

  Future<void> _messageLead(BuildContext context, Lead lead) async {
    final uri = WhatsAppService.shareUri(
      lead.phone,
      'Hi ${lead.name}, thank you for your interest in the '
      '${lead.interestedVehicle} at ALF Cars. Please reply here anytime!',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp is not available.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final soldBooked = MockSeedData.soldBookedVehicles;

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              _Header(colors: colors, theme: theme),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1000 ? 4 : 2;
                  return GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: 132,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    children: [
                      KpiCard(
                        icon: Icons.directions_car,
                        label: 'Total Vehicles',
                        value: '${MockSeedData.totalVehicles}',
                        delta: '+8 this month',
                      ),
                      KpiCard(
                        icon: Icons.check_circle_outline,
                        label: 'Available',
                        value: '${MockSeedData.availableCount}',
                        accent: AppTheme.badgeAvailableText,
                      ),
                      KpiCard(
                        icon: Icons.route_outlined,
                        label: 'On Test Drive',
                        value: '${MockSeedData.onTestDriveCount}',
                        accent: AppTheme.badgeOnTestDriveText,
                      ),
                      KpiCard(
                        icon: Icons.sell_outlined,
                        label: 'Sold & Booked',
                        value:
                            '${MockSeedData.soldCount + MockSeedData.bookedCount}',
                        delta: '24 sold • 12 booked',
                        accent: AppTheme.badgeBookedText,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              Text(
                'Quick Actions',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 18,
                runSpacing: 12,
                children: [
                  QuickActionButton(
                    icon: Icons.add_circle_outline,
                    label: 'Add Vehicle',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AddVehicleStep1Screen(),
                      ),
                    ),
                  ),
                  QuickActionButton(
                    icon: Icons.person_add_alt_1,
                    label: 'Add Lead',
                    onTap: () => onOpenLeads?.call(),
                  ),
                  QuickActionButton(
                    icon: Icons.route_outlined,
                    label: 'Test Drive',
                    onTap: () => onOpenTestDrives?.call(),
                  ),
                  QuickActionButton(
                    icon: Icons.admin_panel_settings_outlined,
                    label: 'Admin PIN',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdminPinScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Sold & Booked Vehicles',
                actionLabel: 'View all',
                onAction: onOpenInventory,
              ),
              const SizedBox(height: 10),
              for (final vehicle in soldBooked.take(3)) ...[
                _SoldBookedRow(vehicle: vehicle),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 16),
              _SectionHeader(
                title: 'Recent Leads',
                actionLabel: 'View all',
                onAction: onOpenLeads,
              ),
              const SizedBox(height: 10),
              for (final lead in MockSeedData.leads.take(4)) ...[
                RecentLeadTile(
                  lead: lead,
                  onTap: () => _showLeadDetails(context, lead),
                  onWhatsApp: () => _messageLead(context, lead),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showLeadDetails(BuildContext context, Lead lead) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lead.name,
                style: Theme.of(sheetContext)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${lead.phone} • ${lead.referralSource.label}',
                style: TextStyle(
                  color: AppColors.of(sheetContext).textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Interested in: ${lead.interestedVehicle}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                lead.notes,
                style: TextStyle(
                  color: AppColors.of(sheetContext).textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.colors, required this.theme});

  final AppColors colors;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning, Alex 👋',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                "Here's what's happening at ALF Cars today.",
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.badgeGreenBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_done_outlined,
                size: 15,
                color: AppTheme.badgeAvailableText,
              ),
              const SizedBox(width: 5),
              Text(
                'Synced 2m ago',
                style: const TextStyle(
                  color: AppTheme.badgeAvailableText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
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
        const SizedBox(width: 8),
        const CircleAvatar(
          radius: 20,
          backgroundColor: AppTheme.primaryGold,
          foregroundColor: Colors.white,
          child: Text(
            'AS',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _SoldBookedRow extends StatelessWidget {
  const _SoldBookedRow({required this.vehicle});

  final VehicleModel vehicle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VehicleDetailScreen(
              vehicleId: vehicle.id,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 52,
                  child: Image.network(
                    vehicle.photos.firstOrNull ?? MockSeedData.fallbackPhoto,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: const Color(0xFFF3EFE6),
                      child: const Icon(Icons.directions_car, size: 24),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      vehicle.formattedPrice,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.of(context).primaryHover,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(status: vehicle.status, compact: true),
            ],
          ),
        ),
      ),
    );
  }
}
