import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/lead.dart';
import '../../services/whatsapp_service.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/lead_tile.dart';
import 'lead_details_screen.dart';
import 'lead_form_screen.dart';

class LeadsTab extends StatefulWidget {
  const LeadsTab({super.key});

  @override
  State<LeadsTab> createState() => _LeadsTabState();
}

class _LeadsTabState extends State<LeadsTab> {
  final TextEditingController _searchController = TextEditingController();
  LeadStatus? _statusFilter;
  ReferralSource? _referralFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _searchController.text.trim().toLowerCase();
    final leads = state.leads.where((lead) {
      if (_statusFilter != null && lead.status != _statusFilter) return false;
      if (_referralFilter != null && lead.referralSource != _referralFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${lead.customerName} ${lead.phone} ${lead.vehicleOfInterest}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leads'),
        actions: [
          IconButton(
            tooltip: 'Filter',
            onPressed: () => _openFilters(state),
            icon: Badge(
              isLabelVisible: _statusFilter != null || _referralFilter != null,
              child: const Icon(Icons.filter_list),
            ),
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
                hintText: 'Search leads…',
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
          Expanded(
            child: leads.isEmpty
                ? const EmptyState(
                    icon: Icons.people_outline,
                    title: 'No leads found',
                    subtitle: 'Tap + to capture a walk-in, call or enquiry.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: leads.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final lead = leads[index];
                      return LeadTile(
                        lead: lead,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LeadDetailsScreen(leadId: lead.id),
                          ),
                        ),
                        onWhatsApp: () async {
                          final ok = await WhatsAppService.shareLead(lead);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'WhatsApp is not installed on this device.',
                                ),
                              ),
                            );
                          }
                        },
                        onStatusChanged: (status) =>
                            state.updateLeadStatus(lead.id, status),
                        onDelete: () => _confirmDelete(context, state, lead),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'leads_fab',
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const LeadFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('New Lead'),
      ),
    );
  }

  void _openFilters(AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filter Leads',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
                const SizedBox(height: 16),
                Text(
                  'Status',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.of(context).textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _statusFilter == null,
                      onSelected: (_) {
                        setState(() => _statusFilter = null);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                    for (final s in LeadStatus.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _statusFilter == s,
                        onSelected: (_) {
                          setState(() => _statusFilter = s);
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Referral Source',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.of(context).textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _referralFilter == null,
                      onSelected: (_) {
                        setState(() => _referralFilter = null);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                    for (final r in ReferralSource.values)
                      ChoiceChip(
                        label: Text(r.label),
                        selected: _referralFilter == r,
                        onSelected: (_) {
                          setState(() => _referralFilter = r);
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState state,
    Lead lead,
  ) async {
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
    }
  }
}
