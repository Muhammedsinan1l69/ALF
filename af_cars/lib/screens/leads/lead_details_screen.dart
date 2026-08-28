import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/lead.dart';
import '../../services/whatsapp_service.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/whatsapp_icon.dart';

class LeadDetailsScreen extends StatelessWidget {
  const LeadDetailsScreen({super.key, required this.leadId});

  final String leadId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lead = state.leadById(leadId);

    if (lead == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lead Details')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Lead not found',
        ),
      );
    }

    final theme = Theme.of(context);
    final (badgeBg, badgeFg, badgeText) = switch (lead.status) {
      LeadStatus.newLead => (
        AppColors.of(context).badgeOrangeBg,
        AppColors.of(context).badgeOrangeText,
        'New Lead',
      ),
      LeadStatus.contacted => (
        AppColors.of(context).primaryLight,
        AppColors.of(context).primaryHover,
        'Contacted',
      ),
      LeadStatus.converted => (
        AppColors.of(context).badgeGreenBg,
        AppColors.of(context).badgeGreenText,
        'Converted',
      ),
      LeadStatus.closed => (
        const Color(0xFFE5E7EB),
        AppColors.of(context).textSecondary,
        'Closed',
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lead Details'),
        actions: [
          IconButton(
            tooltip: 'Share on WhatsApp',
            onPressed: () async {
              final ok = await WhatsAppService.shareLead(lead);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('WhatsApp is not installed on this device.'),
                  ),
                );
              }
            },
            icon: const WhatsAppIcon(size: 20),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') _confirmDelete(context, state, lead);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete lead', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.of(context).primaryLight,
                        foregroundColor: AppColors.of(context).primaryHover,
                        child: Text(
                          lead.customerName.isEmpty
                              ? '?'
                              : lead.customerName.characters.first
                                    .toUpperCase(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lead.customerName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${lead.referralSource.label} • ${timeAgo(lead.createdAt)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            color: badgeFg,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _row(context, Icons.phone_outlined, 'Phone', lead.phone),
                  _row(
                    context,
                    Icons.location_on_outlined,
                    'Location / Address',
                    lead.location.isEmpty ? '—' : lead.location,
                  ),
                  _row(
                    context,
                    Icons.directions_car_outlined,
                    'Vehicle of Interest',
                    lead.vehicleOfInterest,
                  ),
                  _row(
                    context,
                    Icons.currency_rupee,
                    'Budget Range',
                    _budgetLabel(lead),
                  ),
                  _row(
                    context,
                    Icons.share_outlined,
                    'Referral Source',
                    lead.referralSource.label,
                  ),
                  _row(
                    context,
                    Icons.notes_outlined,
                    'Notes',
                    lead.notes.isEmpty ? '—' : lead.notes,
                    multiline: true,
                  ),
                  _row(
                    context,
                    Icons.schedule_outlined,
                    'Created At',
                    formatDate(lead.createdAt),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _advanceStatus(context, state, lead),
            icon: Icon(_nextAction(lead).$2, size: 18),
            label: Text(_nextAction(lead).$1),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Status: ${lead.status.label}. Open the menu for more options.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  (String, IconData) _nextAction(Lead lead) {
    return switch (lead.status) {
      LeadStatus.newLead => ('Mark as Contacted', Icons.call_outlined),
      LeadStatus.contacted => ('Mark as Converted', Icons.check_circle_outline),
      LeadStatus.converted => ('Close Lead', Icons.flag_outlined),
      LeadStatus.closed => ('Reopen Lead', Icons.replay),
    };
  }

  String _budgetLabel(Lead lead) {
    if (!lead.hasBudget) return '—';
    final parts = <String>[
      if (lead.budgetMin != null) 'From ${formatPrice(lead.budgetMin!)}',
      if (lead.budgetMax != null) 'Up to ${formatPrice(lead.budgetMax!)}',
    ];
    return parts.join(' • ');
  }

  void _advanceStatus(BuildContext context, AppState state, Lead lead) {
    final next = switch (lead.status) {
      LeadStatus.newLead => LeadStatus.contacted,
      LeadStatus.contacted => LeadStatus.converted,
      LeadStatus.converted => LeadStatus.closed,
      LeadStatus.closed => LeadStatus.newLead,
    };
    state.updateLeadStatus(lead.id, next);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Lead marked as ${next.label}.')));
  }

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    bool multiline = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.of(context).primaryHover),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState state,
    Lead lead,
  ) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete lead?'),
        content: Text('${lead.customerName}\'s lead will be removed.'),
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
    if (confirmed == true) {
      state.deleteLead(lead.id);
      navigator.pop();
    }
  }
}
