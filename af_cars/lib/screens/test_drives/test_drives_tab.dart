import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/test_drive.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import 'test_drive_log_in_screen.dart';
import 'test_drive_log_out_screen.dart';

class TestDrivesTab extends StatelessWidget {
  const TestDrivesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final active = state.activeTestDrives;
    final history = state.completedTestDrives;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Drives'),
        actions: [
          IconButton(
            tooltip: 'Log test drive out',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TestDriveLogOutScreen()),
            ),
            icon: Icon(Icons.add, color: AppColors.of(context).primaryHover),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Active',
            style:
                theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (active.isEmpty)
            const EmptyState(
              icon: Icons.key,
              title: 'Nothing out right now',
              subtitle: 'Log a vehicle out for a test drive.',
            )
          else
            ...active.map((td) => _ActiveDriveCard(entry: td)),
          const SizedBox(height: 24),
          Text(
            'History',
            style:
                theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const EmptyState(
              icon: Icons.history,
              title: 'No completed drives yet',
            )
          else
            ...history.map((td) => _HistoryDriveCard(entry: td)),
        ],
      ),
    );
  }
}

class _ActiveDriveCard extends StatelessWidget {
  const _ActiveDriveCard({required this.entry});

  final TestDrive entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: AppColors.of(context).primaryLight,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.route_outlined,
                    color: AppColors.of(context).badgeOrangeText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    entry.vehicleTitle,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${entry.salesmanName} • out ${formatTime(entry.timeOut)} • '
              '${formatKm(entry.mileageOut)}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.of(context).textSecondary),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TestDriveLogInScreen(entry: entry),
                  ),
                ),
                icon: const Icon(Icons.login, size: 18),
                label: const Text('Log In / Return'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryDriveCard extends StatelessWidget {
  const _HistoryDriveCard({required this.entry});

  final TestDrive entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.history),
        title: Text(entry.vehicleTitle),
        subtitle: Text(
          '${entry.salesmanName} • ${formatDate(entry.timeOut)}'
          '${entry.distanceKm != null ? ' • ${formatKm(entry.distanceKm!)}' : ''}',
        ),
        trailing: entry.distanceKm != null
            ? Text(
                formatKm(entry.distanceKm!),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              )
            : null,
      ),
    );
  }
}
