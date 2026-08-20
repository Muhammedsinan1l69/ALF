import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/empty_state.dart';
import 'inventory/vehicle_detail_screen.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final alerts = state.matchAlerts;

    return Scaffold(
      appBar: AppBar(
        title: Text('Alerts (${alerts.length})'),
      ),
      body: alerts.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none,
              title: 'No new matches',
              subtitle: 'New vehicle matches for your open leads will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: alerts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.of(context).primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.star,
                              color: AppColors.of(context).primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                alert.vehicle.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Matches ${alert.lead.customerName} — '
                                '${alert.lead.vehicleOfInterest}',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.of(context).textSecondary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => VehicleDetailScreen(
                                  vehicleId: alert.vehicle.id),
                            ),
                          ),
                          child: const Text('View'),
                        ),
                        IconButton(
                          tooltip: 'Dismiss',
                          onPressed: () => state.acknowledgeMatch(alert),
                          icon: Icon(Icons.close,
                              size: 18, color: AppColors.of(context).textSecondary),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
