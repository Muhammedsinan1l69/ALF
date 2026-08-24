import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ids.dart';
import '../../mock/seed_data.dart';
import '../../models/lead_model.dart';
import '../../services/whatsapp_service.dart';
import '../../widgets/filter_menu_chip.dart';
import '../../widgets/recent_lead_tile.dart';

class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key});

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  late final List<Lead> _leads = List.of(MockSeedData.leads);
  final TextEditingController _searchController = TextEditingController();
  ReferralSource? _source;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Lead> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    return _leads.where((lead) {
      final matchesQuery = query.isEmpty ||
          lead.name.toLowerCase().contains(query) ||
          lead.phone.contains(query) ||
          lead.interestedVehicle.toLowerCase().contains(query);
      final matchesSource = _source == null || lead.referralSource == _source;
      return matchesQuery && matchesSource;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> _messageLead(Lead lead) async {
    final uri = WhatsAppService.shareUri(
      lead.phone,
      'Hi ${lead.name}, thank you for your interest in the '
      '${lead.interestedVehicle} at ALF Cars. Please reply here anytime!',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp is not available.')),
        );
      }
    }
  }

  Future<void> _addLead() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final vehicleController = TextEditingController();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add New Lead',
              style: Theme.of(sheetContext)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Customer name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: vehicleController,
              decoration: const InputDecoration(
                labelText: 'Interested vehicle',
                prefixIcon: Icon(Icons.directions_car_outlined),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty ||
                      phoneController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(
                        content: Text('Name and phone are required.'),
                      ),
                    );
                    return;
                  }
                  Navigator.of(sheetContext).pop(true);
                },
                child: const Text('Save Lead'),
              ),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _leads.insert(
          0,
          Lead(
            id: generateId('lead'),
            name: nameController.text.trim(),
            phone: phoneController.text.trim(),
            interestedVehicle: vehicleController.text.trim().isEmpty
                ? 'Not specified'
                : vehicleController.text.trim(),
            referralSource: ReferralSource.walkIn,
            notes: 'Added from the app.',
            date: DateTime.now(),
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lead added successfully.')),
      );
    }
    nameController.dispose();
    phoneController.dispose();
    vehicleController.dispose();
  }

  void _showDetails(Lead lead) {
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
              const SizedBox(height: 16),
              Text(
                'Added ${formatDate(lead.date)}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.of(sheetContext).textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final filtered = _filtered;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Leads',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${_leads.length} leads • '
                              '${_leads.where((l) => l.date.isAfter(DateTime.now().subtract(const Duration(days: 1)))).length} new today',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search by name, phone or vehicle...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilterMenuChip<ReferralSource>(
                      label: 'Source',
                      icon: Icons.filter_alt_outlined,
                      selected: _source,
                      options: [
                        for (final source in ReferralSource.values)
                          (source, source.label),
                      ],
                      onSelected: (value) =>
                          setState(() => _source = value),
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 52,
                                color: colors.textSecondary
                                    .withValues(alpha: 0.55),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No leads found',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final lead = filtered[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: RecentLeadTile(
                                lead: lead,
                                onTap: () => _showDetails(lead),
                                onWhatsApp: () => _messageLead(lead),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addLead,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Lead'),
      ),
    );
  }
}
