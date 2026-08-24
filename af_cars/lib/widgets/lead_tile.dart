import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../data/models/lead.dart';
import 'whatsapp_icon.dart';

class LeadTile extends StatelessWidget {
  const LeadTile({
    super.key,
    required this.lead,
    this.onTap,
    this.onWhatsApp,
    this.onStatusChanged,
    this.onDelete,
  });

  final Lead lead;
  final VoidCallback? onTap;
  final VoidCallback? onWhatsApp;
  final ValueChanged<LeadStatus>? onStatusChanged;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              child: Text(
                lead.customerName.isEmpty
                    ? '?'
                    : lead.customerName.characters.first.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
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
                          lead.customerName,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      _statusChip(context, theme),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lead.phone,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lead.vehicleOfInterest.isEmpty
                        ? 'Vehicle interest not specified'
                        : 'Interested in: ${lead.vehicleOfInterest}',
                    style: theme.textTheme.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (lead.hasBudget) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Budget: ${_budgetLabel(lead)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.of(context).primaryHover,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${lead.referralSource.label} • ${timeAgo(lead.createdAt)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  tooltip: 'Share on WhatsApp',
                  onPressed: onWhatsApp,
                  icon: const WhatsAppIcon(size: 20),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Update status',
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete?.call();
                      return;
                    }
                    final status = LeadStatus.values
                        .where((s) => 'status_${s.name}' == value)
                        .firstOrNull;
                    if (status != null) onStatusChanged?.call(status);
                  },
                  itemBuilder: (_) => [
                    ...LeadStatus.values.map(
                      (s) => PopupMenuItem(
                        value: 'status_${s.name}',
                        child: Text(s.label),
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                  icon: const Icon(Icons.more_vert),
                ),
              ],
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(BuildContext context, ThemeData theme) {
    final (bg, fg) = switch (lead.status) {
      LeadStatus.newLead => (AppColors.of(context).badgeOrangeBg, AppColors.of(context).badgeOrangeText),
      LeadStatus.contacted =>
        (AppColors.of(context).primaryLight, AppColors.of(context).primaryHover),
      LeadStatus.converted =>
        (AppColors.of(context).badgeGreenBg, AppColors.of(context).badgeGreenText),
      LeadStatus.closed => (const Color(0xFFE5E7EB), AppColors.of(context).textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        lead.status.label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }

  String _budgetLabel(Lead lead) {
    if (lead.budgetMin != null && lead.budgetMax != null) {
      return '${formatPrice(lead.budgetMin!)} – ${formatPrice(lead.budgetMax!)}';
    }
    if (lead.budgetMin != null) return 'From ${formatPrice(lead.budgetMin!)}';
    if (lead.budgetMax != null) return 'Up to ${formatPrice(lead.budgetMax!)}';
    return '';
  }
}
