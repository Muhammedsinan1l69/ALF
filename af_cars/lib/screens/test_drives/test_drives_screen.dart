import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ids.dart';
import '../../mock/seed_data.dart';
import '../../models/test_drive_entry.dart';
import '../../widgets/kpi_card.dart';

class TestDrivesScreen extends StatefulWidget {
  const TestDrivesScreen({super.key});

  @override
  State<TestDrivesScreen> createState() => _TestDrivesScreenState();
}

class _TestDrivesScreenState extends State<TestDrivesScreen> {
  late final List<TestDriveEntry> _entries = List.of(MockSeedData.testDrives);

  Future<void> _startTestDrive() async {
    final available = MockSeedData.availableVehicles.take(6).toList();
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Start Test Drive',
                style: Theme.of(sheetContext)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Pick an available vehicle',
                style: TextStyle(
                  color: AppColors.of(sheetContext).textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              for (final vehicle in available)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.directions_car_outlined),
                  title: Text(
                    vehicle.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(vehicle.formattedPrice),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(vehicle.title),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _entries.insert(
          0,
          TestDriveEntry(
            id: generateId('td'),
            vehicleTitle: selected,
            customerName: 'Walk-in customer',
            phone: '',
            date: DateTime.now(),
            status: TestDriveStatus.active,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Test drive started for $selected.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = _entries
        .where((e) => e.status == TestDriveStatus.active)
        .length;
    final today = _entries
        .where((e) =>
            e.date.year == DateTime.now().year &&
            e.date.month == DateTime.now().month &&
            e.date.day == DateTime.now().day)
        .length;
    final completed = _entries
        .where((e) => e.status == TestDriveStatus.completed)
        .length;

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
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Text(
                    'Test Drives',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: KpiCard(
                          icon: Icons.route_outlined,
                          label: 'Active Now',
                          value: '$active',
                          accent: AppTheme.badgeOnTestDriveText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: KpiCard(
                          icon: Icons.today_outlined,
                          label: 'Today',
                          value: '$today',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: KpiCard(
                          icon: Icons.check_circle_outline,
                          label: 'Completed',
                          value: '$completed',
                          accent: AppTheme.badgeAvailableText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: _entries.length,
                    itemBuilder: (context, index) {
                      final entry = _entries[index];
                      return _TestDriveCard(entry: entry);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startTestDrive,
        icon: const Icon(Icons.add),
        label: const Text('New Test Drive'),
      ),
    );
  }
}

class _TestDriveCard extends StatelessWidget {
  const _TestDriveCard({required this.entry});

  final TestDriveEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final (background, foreground) = switch (entry.status) {
      TestDriveStatus.active =>
        (colors.badgeOrangeBg, colors.badgeOrangeText),
      TestDriveStatus.completed =>
        (colors.badgeGreenBg, colors.badgeGreenText),
      TestDriveStatus.upcoming =>
        (colors.badgeBlueBg, colors.badgeBlueText),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.directions_car_outlined,
                color: colors.primaryHover,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.vehicleTitle,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.customerName.isEmpty
                        ? formatDateTime(entry.date)
                        : '${entry.customerName} • '
                            '${formatDateTime(entry.date)}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colors.textSecondary),
                  ),
                  if (entry.mileageOut != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      entry.durationLabel == null
                          ? 'Out at ${formatKm(entry.mileageOut!)}'
                          : 'Out ${formatKm(entry.mileageOut!)} • '
                              'In ${formatKm(entry.mileageIn!)} • '
                              '${entry.durationLabel}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                entry.status.label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
