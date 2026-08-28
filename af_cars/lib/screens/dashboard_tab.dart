import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../data/models/lead.dart';
import '../data/models/test_drive.dart';
import '../services/whatsapp_service.dart';
import '../state/app_state.dart';
import '../widgets/empty_state.dart';
import '../widgets/whatsapp_icon.dart';
import 'alerts_screen.dart';
import 'leads/lead_details_screen.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  bool _bannerDismissed = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final alerts = state.matchAlerts;
    final recentLeads = state.leads.take(5).toList();
    final activeDrives = state.activeTestDrives.take(5).toList();
    final salesman = state.settings.salesmanName;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _Header(
              salesman: salesman,
              pendingSync: state.pendingSyncCount,
              alertCount: alerts.length,
              onAlertsTap: () => _openAlerts(context),
            ),
            const SizedBox(height: 20),
            _MetricsRow(state: state),
            if (!_bannerDismissed && alerts.isNotEmpty) ...[
              const SizedBox(height: 16),
              _MatchBanner(
                count: alerts.length,
                onViewMatches: () => _openAlerts(context),
                onClose: () => setState(() => _bannerDismissed = true),
              ),
            ],
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 760;
                final leadsCard = _RecentLeadsCard(
                  leads: recentLeads,
                  onViewAll: () => widget.onNavigate(2),
                  onLeadTap: (lead) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LeadDetailsScreen(leadId: lead.id),
                    ),
                  ),
                  onWhatsApp: (lead) => _shareLead(context, state, lead),
                );
                final drivesCard = _TestDrivesCard(
                  drives: activeDrives,
                  onViewAll: () => widget.onNavigate(6),
                );
                if (twoColumns) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: leadsCard),
                      const SizedBox(width: 16),
                      Expanded(child: drivesCard),
                    ],
                  );
                }
                return Column(
                  children: [leadsCard, const SizedBox(height: 16), drivesCard],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openAlerts(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AlertsScreen()));
  }

  Future<void> _shareLead(
    BuildContext context,
    AppState state,
    Lead lead,
  ) async {
    if (!isPhoneValid(lead.phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lead phone number looks invalid.')),
      );
      return;
    }
    final ok = await WhatsAppService.shareLead(lead);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp is not installed on this device.'),
        ),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.salesman,
    required this.pendingSync,
    required this.alertCount,
    required this.onAlertsTap,
  });

  final String salesman;
  final int pendingSync;
  final int alertCount;
  final VoidCallback onAlertsTap;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final greeting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$_greeting, $salesman',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.of(context).textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Here's what's happening at your showroom today.",
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ],
    );
    final actions = <Widget>[
      _SyncChip(pending: pendingSync),
      const SizedBox(width: 10),
      _IconButtonWithBadge(
        icon: Icons.notifications_outlined,
        badge: alertCount,
        tooltip: 'Alerts',
        onTap: onAlertsTap,
      ),
      const SizedBox(width: 10),
      CircleAvatar(
        radius: 18,
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.of(context).primary,
                AppColors.of(context).navy,
              ],
            ),
          ),
          alignment: Alignment.center,
          child: const Text(
            'S',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              greeting,
              const SizedBox(height: 12),
              Row(children: actions),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: greeting),
            const SizedBox(width: 12),
            ...actions,
          ],
        );
      },
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.pending});

  final int pending;

  @override
  Widget build(BuildContext context) {
    final synced = pending == 0;
    final color = synced
        ? AppColors.of(context).badgeGreenText
        : AppColors.of(context).badgeOrangeText;
    final background = synced
        ? AppColors.of(context).badgeGreenBg
        : AppColors.of(context).badgeOrangeBg;
    return Tooltip(
      message: synced
          ? 'All changes saved locally. Cloud sync arrives in Phase 2.'
          : '$pending change(s) pending cloud sync',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  synced
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_upload_outlined,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 4),
                Text(
                  synced ? 'Synced' : 'Pending',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            Text(
              synced ? 'Last sync: local' : '$pending item(s)',
              style: TextStyle(color: color, fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconButtonWithBadge extends StatelessWidget {
  const _IconButtonWithBadge({
    required this.icon,
    required this.badge,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final int badge;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          icon: Icon(icon, color: AppColors.of(context).textPrimary),
        ),
        if (badge > 0)
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.of(context).primary,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                '$badge',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MetricsRow extends StatelessWidget {
  const _MetricsRow({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 4 : 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _MetricCard(
              label: 'Total Vehicles',
              value: state.totalVehicles,
              subtitle: 'Inventory',
              icon: Icons.directions_car,
              color: AppColors.of(context).primaryHover,
              width: _cardWidth(constraints.maxWidth, columns),
            ),
            _MetricCard(
              label: 'On Test Drive',
              value: state.onTestDriveCount,
              subtitle: 'Cars out',
              icon: Icons.route_outlined,
              color: AppColors.of(context).badgeOrangeText,
              width: _cardWidth(constraints.maxWidth, columns),
            ),
            _MetricCard(
              label: 'Booked',
              value: state.bookedCount,
              subtitle: 'Reserved',
              icon: Icons.event_available_outlined,
              color: AppColors.of(context).badgeBlueText,
              width: _cardWidth(constraints.maxWidth, columns),
            ),
            _MetricCard(
              label: 'Sold',
              value: state.soldCount,
              subtitle: 'Delivered',
              icon: Icons.sell_outlined,
              color: AppColors.of(context).badgeGreenText,
              width: _cardWidth(constraints.maxWidth, columns),
            ),
            _MetricCard(
              label: 'Total Leads',
              value: state.leads.length,
              subtitle: 'Enquiries',
              icon: Icons.people_outline,
              color: const Color(0xFF4F6DF5),
              width: _cardWidth(constraints.maxWidth, columns),
            ),
            _MetricCard(
              label: 'New Matches',
              value: state.matchAlerts.length,
              subtitle: 'Today',
              icon: Icons.star_outline,
              color: AppColors.of(context).primary,
              width: _cardWidth(constraints.maxWidth, columns),
            ),
          ],
        );
      },
    );
  }

  double _cardWidth(double maxWidth, int columns) {
    final gaps = (columns - 1) * 12.0;
    return (maxWidth - gaps) / columns;
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.width,
  });

  final String label;
  final int value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withValues(alpha: 0.16),
                      color.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$value',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.of(context).textPrimary,
                      ),
                    ),
                    Text(
                      '$label • $subtitle',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.of(context).textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchBanner extends StatelessWidget {
  const _MatchBanner({
    required this.count,
    required this.onViewMatches,
    required this.onClose,
  });

  final int count;
  final VoidCallback onViewMatches;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(Icons.star, color: AppColors.of(context).primary);
    final text = Expanded(
      child: Text(
        '$count New vehicle match${count == 1 ? '' : 'es'} '
        'found for your leads',
        style: TextStyle(
          color: AppColors.of(context).textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final viewButton = FilledButton(
      onPressed: onViewMatches,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: const Text('View Matches'),
    );
    final closeButton = IconButton(
      tooltip: 'Dismiss',
      onPressed: onClose,
      icon: Icon(
        Icons.close,
        size: 18,
        color: AppColors.of(context).textSecondary,
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.of(context).primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.of(context).primary.withValues(alpha: 0.35),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    icon,
                    const SizedBox(width: 10),
                    text,
                    closeButton,
                  ],
                ),
                const SizedBox(height: 6),
                Align(alignment: Alignment.centerRight, child: viewButton),
              ],
            );
          }
          return Row(
            children: [
              icon,
              const SizedBox(width: 10),
              text,
              const SizedBox(width: 8),
              viewButton,
              closeButton,
            ],
          );
        },
      ),
    );
  }
}

class _RecentLeadsCard extends StatelessWidget {
  const _RecentLeadsCard({
    required this.leads,
    required this.onViewAll,
    required this.onLeadTap,
    required this.onWhatsApp,
  });

  final List<Lead> leads;
  final VoidCallback onViewAll;
  final ValueChanged<Lead> onLeadTap;
  final ValueChanged<Lead> onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  'Recent Leads',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(onPressed: onViewAll, child: const Text('View All')),
              ],
            ),
            if (leads.isEmpty)
              const EmptyState(
                icon: Icons.people_outline,
                title: 'No leads yet',
                subtitle: 'Capture your first walk-in enquiry.',
              )
            else
              ...leads.map((lead) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.of(context).primaryLight,
                    foregroundColor: AppColors.of(context).primaryHover,
                    child: Text(
                      lead.customerName.isEmpty
                          ? '?'
                          : lead.customerName.characters.first.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          lead.customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (lead.status == LeadStatus.newLead)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.of(context).badgeOrangeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'New',
                            style: TextStyle(
                              color: AppColors.of(context).badgeOrangeText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lead.phone,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                      Text(
                        'Interested in ${lead.vehicleOfInterest}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      if (lead.hasBudget)
                        Text(
                          _budgetLabel(lead),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.of(context).primaryHover,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Text(
                        timeAgo(lead.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.of(context).textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    tooltip: 'Share on WhatsApp',
                    onPressed: () => onWhatsApp(lead),
                    icon: const WhatsAppIcon(size: 20),
                  ),
                  onTap: () => onLeadTap(lead),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _TestDrivesCard extends StatelessWidget {
  const _TestDrivesCard({required this.drives, required this.onViewAll});

  final List<TestDrive> drives;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  'Test Drives',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(onPressed: onViewAll, child: const Text('View All')),
              ],
            ),
            if (drives.isEmpty)
              const EmptyState(
                icon: Icons.key,
                title: 'No active test drives',
                subtitle: 'Log a vehicle out to get started.',
              )
            else
              ...drives.map((td) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.of(context).badgeOrangeBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.route_outlined,
                      color: AppColors.of(context).badgeOrangeText,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    td.vehicleTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${td.salesmanName} • out ${formatTime(td.timeOut)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.of(context).textSecondary,
                    ),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.of(context).badgeOrangeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'ONGOING',
                      style: TextStyle(
                        color: AppColors.of(context).badgeOrangeText,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

String _budgetLabel(Lead lead) {
  if (lead.budgetMin != null && lead.budgetMax != null) {
    return 'Budget: ${formatPrice(lead.budgetMin!)} – '
        '${formatPrice(lead.budgetMax!)}';
  }
  if (lead.budgetMin != null) {
    return 'Budget: From ${formatPrice(lead.budgetMin!)}';
  }
  if (lead.budgetMax != null) {
    return 'Budget: Up to ${formatPrice(lead.budgetMax!)}';
  }
  return '';
}
