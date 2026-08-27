import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/lead.dart';
import '../../data/models/vehicle.dart';
import '../../services/whatsapp_service.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/vehicle_photo.dart';
import '../../widgets/whatsapp_share_sheet.dart';

/// Lets the salesman pick an inventory car to send to a lead. Tapping a car
/// opens the WhatsApp / WhatsApp Business share sheet with the car photo
/// (when available) and the full details pre-filled for the lead's number.
class ShareVehicleScreen extends StatefulWidget {
  const ShareVehicleScreen({
    super.key,
    required this.lead,
    this.initialVehicleId,
  });

  final Lead lead;

  /// A vehicle worth highlighting first, e.g. one Smart Match just found.
  final String? initialVehicleId;

  @override
  State<ShareVehicleScreen> createState() => _ShareVehicleScreenState();
}

class _ShareVehicleScreenState extends State<ShareVehicleScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _searchController.text.trim().toLowerCase();
    final vehicles = state.vehicles
        .where((v) => v.status != VehicleStatus.sold)
        .where((v) {
          if (query.isEmpty) return true;
          final haystack =
              '${v.brand} ${v.model} ${v.year} ${v.registration} '
                      '${v.fuelType.label} ${v.transmission.label}'
                  .toLowerCase();
          return haystack.contains(query);
        })
        .toList()
      ..sort((a, b) {
        if (widget.initialVehicleId != null) {
          if (a.id == widget.initialVehicleId) return -1;
          if (b.id == widget.initialVehicleId) return 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Share a vehicle')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search brand, model, year...',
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              'Select a car to send to '
              '${widget.lead.customerName.isEmpty ? 'the customer' : widget.lead.customerName} '
              '(${widget.lead.phone}).',
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: vehicles.isEmpty
                ? EmptyState(
                    icon: Icons.directions_car_outlined,
                    title: 'No vehicles found',
                    subtitle:
                        'Try a different search, or add a vehicle to inventory first.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: vehicles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _vehicleTile(context, vehicles[index]),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextButton.icon(
                onPressed: _sendPlainMessage,
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: const Text('Send a plain message instead'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vehicleTile(BuildContext context, Vehicle vehicle) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final photo = vehicle.photos.firstOrNull;
    final photoUrl = (photo?.startsWith('http') ?? false) ? photo : null;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _confirmShare(vehicle),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 76,
                  height: 58,
                  child: VehiclePhoto(
                    path: photo,
                    url: photoUrl,
                  ),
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
                            vehicle.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        StatusBadge(status: vehicle.status),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${vehicle.fuelType.label} \u2022 '
                      '${vehicle.transmission.label} \u2022 '
                      '${formatKm(vehicle.odometerKm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.textSecondary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatPrice(vehicle.price),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.primaryHover,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmShare(Vehicle vehicle) async {
    if (!isPhoneValid(widget.lead.phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lead phone number looks invalid. Edit the lead first.'),
        ),
      );
      return;
    }
    final state = context.read<AppState>();
    final photo = vehicle.photos.firstOrNull;
    final photoUrl = (photo?.startsWith('http') ?? false) ? photo : null;
    final message = WhatsAppService.leadMessage(
      widget.lead,
      vehicle: vehicle,
      showroomName: state.settings.showroomName,
    );
    await showWhatsAppShareFlow(
      context,
      phone: widget.lead.phone,
      message: message,
      photoPath: photo,
      photoUrl: photoUrl,
      title: 'Share ${vehicle.title}',
    );
  }

  Future<void> _sendPlainMessage() async {
    if (!isPhoneValid(widget.lead.phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lead phone number looks invalid. Edit the lead first.'),
        ),
      );
      return;
    }
    await showWhatsAppShareFlow(
      context,
      phone: widget.lead.phone,
      message: WhatsAppService.leadMessage(widget.lead),
      title: 'Message ${widget.lead.customerName}',
    );
  }
}
