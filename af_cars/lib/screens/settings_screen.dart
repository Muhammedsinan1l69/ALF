import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../state/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Switch between day and night mode.',
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<ThemeMode>(
                    groupValue: state.themeMode,
                    onChanged: (v) {
                      if (v != null) state.setThemeMode(v);
                    },
                    child: const Column(
                      children: [
                        RadioListTile<ThemeMode>(
                          value: ThemeMode.light,
                          title: Text('Day mode'),
                          subtitle: Text('Light theme'),
                          secondary: Icon(Icons.light_mode_outlined),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                        RadioListTile<ThemeMode>(
                          value: ThemeMode.dark,
                          title: Text('Night mode'),
                          subtitle: Text('Dark theme'),
                          secondary: Icon(Icons.dark_mode_outlined),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                        RadioListTile<ThemeMode>(
                          value: ThemeMode.system,
                          title: Text('Auto'),
                          subtitle: Text('Follow device settings'),
                          secondary: Icon(Icons.brightness_auto_outlined),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Admin phone (OTP recovery)'),
                  subtitle: Text(
                    state.settings.adminPhone ?? 'Not set — required for PIN reset',
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _editPhone(context, state),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Salesman name'),
                  subtitle: Text(state.settings.salesmanName),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _editText(
                    context,
                    title: 'Salesman name',
                    initial: state.settings.salesmanName,
                    onSave: (v) => state.settings.setSalesmanName(v),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('Showroom name'),
                  subtitle: Text(state.settings.showroomName),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _editText(
                    context,
                    title: 'Showroom name',
                    initial: state.settings.showroomName,
                    onSave: (v) => state.settings.setShowroomName(v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('AF Cars — Phase 1'),
              subtitle: Text(
                'Offline-first build. Firebase cloud sync, SMS OTP and '
                'WhatsApp photo attachments arrive in Phases 2–3.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _editPhone(BuildContext context, AppState state) {
    final controller = TextEditingController(text: state.settings.adminPhone);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Admin phone number'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone',
            prefixIcon: Icon(Icons.phone),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!isPhoneValid(controller.text)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Enter a valid phone number.')),
                );
                return;
              }
              state.settings.setAdminPhone(controller.text.trim());
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editText(
    BuildContext context, {
    required String title,
    required String initial,
    required Future<void> Function(String) onSave,
  }) {
    final controller = TextEditingController(text: initial);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) onSave(value);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
