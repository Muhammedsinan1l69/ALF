import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../services/photo_upload_service.dart';
import '../services/sync_service.dart';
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
          _CloudSyncCard(state: state),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Admin phone'),
                  subtitle: Text(state.settings.adminPhone ?? 'Not set'),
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
                    onSave: (v) async {
                      await state.settings.setShowroomName(v);
                      await state.syncService.pushPending();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('ALF Cars'),
              subtitle: Text(
                'Works offline. Supabase sync keeps the admin phone and PIN '
                'shared across every device.',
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
              state.syncService.pushPending();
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

class _CloudSyncCard extends StatelessWidget {
  const _CloudSyncCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final sync = state.syncStatus;
    final (label, color, bg) = switch (sync.status) {
      SyncConnectionStatus.connected => (
        'Connected',
        colors.badgeGreenText,
        colors.badgeGreenBg,
      ),
      SyncConnectionStatus.connecting => (
        'Connecting…',
        colors.badgeOrangeText,
        colors.badgeOrangeBg,
      ),
      SyncConnectionStatus.error => (
        'Needs attention',
        colors.badgeRedText,
        colors.badgeRedBg,
      ),
      SyncConnectionStatus.localOnly => (
        'Local only',
        colors.textSecondary,
        colors.background,
      ),
    };
    final lastSynced = sync.lastSyncedAt == null
        ? 'Not synced yet'
        : 'Last synced ${formatTime(sync.lastSyncedAt!)}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Cloud Sync',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_done_outlined, size: 14, color: color),
                      const SizedBox(width: 5),
                      Text(
                        label,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              sync.status == SyncConnectionStatus.localOnly
                  ? 'Supabase is not configured yet. Add your project URL and '
                      'anon (publishable) key in '
                      'lib/core/supabase/supabase_options.dart to '
                      'enable '
                      'multi-device sync.'
                  : 'Vehicles, leads, test drives, admin phone and PIN stay '
                      'in sync across all devices.',
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
            if (sync.error != null &&
                sync.status == SyncConnectionStatus.error) ...[
              const SizedBox(height: 8),
              Text(
                sync.error!,
                style: TextStyle(
                  color: colors.badgeRedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            const _PhotoStorageHealth(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$lastSynced • ${state.pendingSyncCount} pending',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    state.syncService.pushPending();
                    state.syncService.pull();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Sync started.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.sync, size: 18),
                  label: const Text('Sync Now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoStorageHealth extends StatefulWidget {
  const _PhotoStorageHealth();

  @override
  State<_PhotoStorageHealth> createState() => _PhotoStorageHealthState();
}

class _PhotoStorageHealthState extends State<_PhotoStorageHealth> {
  late Future<String> _health;

  @override
  void initState() {
    super.initState();
    _health = PhotoUploadService.describeStorageHealth();
  }

  void _refresh() {
    setState(() {
      _health = PhotoUploadService.describeStorageHealth();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return FutureBuilder<String>(
      future: _health,
      builder: (context, snapshot) {
        final label = switch (snapshot) {
          AsyncSnapshot(hasData: true, data: final data) => data!,
          AsyncSnapshot(hasError: true) => 'Storage check failed',
          _ => 'Checking photo storage…',
        };
        final (icon, color) = label.contains('failed') ||
                label.contains('Missing') ||
                label.contains('not configured')
            ? (Icons.error_outline, colors.badgeRedText)
            : (Icons.photo_library_outlined, colors.badgeGreenText);
        return Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Photos: $label',
                style: TextStyle(color: colors.textSecondary, fontSize: 12),
              ),
            ),
            InkWell(
              onTap: _refresh,
              child: Icon(
                Icons.refresh,
                size: 15,
                color: colors.textSecondary,
              ),
            ),
          ],
        );
      },
    );
  }
}
