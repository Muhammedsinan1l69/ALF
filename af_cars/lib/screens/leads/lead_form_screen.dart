import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/lead.dart';
import '../../state/app_state.dart';

class LeadFormScreen extends StatefulWidget {
  const LeadFormScreen({super.key});

  @override
  State<LeadFormScreen> createState() => _LeadFormScreenState();
}

class _LeadFormScreenState extends State<LeadFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _budgetMinController = TextEditingController();
  final _budgetMaxController = TextEditingController();
  final _interestController = TextEditingController();
  final _notesController = TextEditingController();
  ReferralSource _referral = ReferralSource.walkIn;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _budgetMinController.dispose();
    _budgetMaxController.dispose();
    _interestController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('New Lead')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Customer Name *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter customer name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (WhatsApp) *',
                hintText: 'e.g. 98765 43210',
                prefixIcon: Icon(Icons.phone),
              ),
              validator: (v) => isPhoneValid(v ?? '')
                  ? null
                  : 'Enter a valid 10-digit mobile number.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location / Address',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Budget Range (optional)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _budgetMinController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Min (₹)',
                      hintText: 'e.g. 800000',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: _validateBudget,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _budgetMaxController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max (₹)',
                      hintText: 'e.g. 1500000',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: _validateBudget,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _interestController,
              decoration: const InputDecoration(
                labelText: 'Vehicle of Interest *',
                hintText: 'e.g. 2020–2022 Hyundai Creta Diesel Auto',
                prefixIcon: Icon(Icons.directions_car_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Describe the vehicle they want'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ReferralSource>(
              initialValue: _referral,
              decoration: const InputDecoration(
                labelText: 'Referral Source',
                prefixIcon: Icon(Icons.share_outlined),
              ),
              items: ReferralSource.values
                  .map((r) =>
                      DropdownMenuItem(value: r, child: Text(r.label)))
                  .toList(),
              onChanged: (r) => setState(() => _referral = r ?? ReferralSource.walkIn),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text('Save Lead'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Leads are saved instantly on this device and sync to the '
              'showroom cloud when online.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<AppState>();
    final minBudget = double.tryParse(_budgetMinController.text.trim());
    final maxBudget = double.tryParse(_budgetMaxController.text.trim());
    if (minBudget != null &&
        maxBudget != null &&
        minBudget > maxBudget) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum budget cannot be higher than maximum.'),
        ),
      );
      return;
    }
    state.addLead(
      Lead(
        customerName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        location: _locationController.text.trim(),
        budgetMin: minBudget,
        budgetMax: maxBudget,
        vehicleOfInterest: _interestController.text.trim(),
        referralSource: _referral,
        notes: _notesController.text.trim(),
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Lead saved. Smart match alerts will appear '
          'when a matching car is added.')),
    );
  }

  String? _validateBudget(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < 0) return 'Enter a valid amount';
    return null;
  }
}
