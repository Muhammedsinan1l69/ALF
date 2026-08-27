import 'dart:io';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/vehicle_model.dart';
import 'status_pill.dart';
import 'whatsapp_icon.dart';

/// Grid card used by the responsive inventory grid.
class VehicleCardView extends StatefulWidget {
  const VehicleCardView({
    super.key,
    required this.vehicle,
    this.isFavorite = false,
    this.onTap,
    this.onMenuSelected,
    this.onFavoriteChanged,
  });

  final VehicleModel vehicle;
  final bool isFavorite;
  final VoidCallback? onTap;
  final ValueChanged<String>? onMenuSelected;
  final ValueChanged<bool>? onFavoriteChanged;

  @override
  State<VehicleCardView> createState() => _VehicleCardViewState();
}

class _VehicleCardViewState extends State<VehicleCardView> {
  late bool _favorite = widget.isFavorite;

  @override
  void didUpdateWidget(VehicleCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _favorite = widget.isFavorite;
    }
  }

  void _toggleFavorite() {
    setState(() => _favorite = !_favorite);
    widget.onFavoriteChanged?.call(_favorite);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: VehiclePhoto(
                    path: widget.vehicle.photos.firstOrNull,
                    url: _photoUrl(widget.vehicle.photos.firstOrNull),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: StatusPill(status: widget.vehicle.status, compact: true),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: _FavoriteButton(
                    active: _favorite,
                    onTap: _toggleFavorite,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.vehicle.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${widget.vehicle.fuelType.label} • '
                    '${widget.vehicle.transmission.label} • '
                    '${widget.vehicle.formattedKm}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.of(context).textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.vehicle.formattedPrice,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.of(context).primaryHover,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Vehicle actions',
                        onSelected: widget.onMenuSelected,
                        itemBuilder: (_) => _menuEntries(context),
                        icon: const Icon(Icons.more_vert, size: 20),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact horizontal tile used when the inventory is in list mode.
class VehicleListTile extends StatefulWidget {
  const VehicleListTile({
    super.key,
    required this.vehicle,
    this.isFavorite = false,
    this.onTap,
    this.onMenuSelected,
    this.onFavoriteChanged,
  });

  final VehicleModel vehicle;
  final bool isFavorite;
  final VoidCallback? onTap;
  final ValueChanged<String>? onMenuSelected;
  final ValueChanged<bool>? onFavoriteChanged;

  @override
  State<VehicleListTile> createState() => _VehicleListTileState();
}

class _VehicleListTileState extends State<VehicleListTile> {
  late bool _favorite = widget.isFavorite;

  @override
  void didUpdateWidget(VehicleListTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _favorite = widget.isFavorite;
    }
  }

  void _toggleFavorite() {
    setState(() => _favorite = !_favorite);
    widget.onFavoriteChanged?.call(_favorite);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 104,
                  height: 76,
                  child: VehiclePhoto(
                    path: widget.vehicle.photos.firstOrNull,
                    url: _photoUrl(widget.vehicle.photos.firstOrNull),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.vehicle.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${widget.vehicle.year} • '
                      '${widget.vehicle.fuelType.label} • '
                      '${widget.vehicle.formattedKm}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.of(context).textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          widget.vehicle.formattedPrice,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.of(context).primaryHover,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill(status: widget.vehicle.status, compact: true),
                      ],
                    ),
                  ],
                ),
              ),
              _FavoriteButton(active: _favorite, onTap: _toggleFavorite),
              PopupMenuButton<String>(
                tooltip: 'Vehicle actions',
                onSelected: widget.onMenuSelected,
                itemBuilder: (_) => _menuEntries(context),
                icon: const Icon(Icons.more_vert, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<PopupMenuEntry<String>> _menuEntries(BuildContext context) {
  final colors = AppColors.of(context);
  return [
    const PopupMenuItem(value: 'details', child: Text('View Details')),
    PopupMenuItem(
      value: 'whatsapp',
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: const WhatsAppIcon(size: 18),
        title: const Text('Share on WhatsApp'),
      ),
    ),
    const PopupMenuDivider(),
    PopupMenuItem(
      value: 'mark_booked',
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(Icons.event_available_outlined,
            color: colors.badgeBlueText, size: 19),
        title: const Text('Mark as Booked'),
      ),
    ),
    PopupMenuItem(
      value: 'mark_sold',
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(Icons.sell_outlined,
            color: colors.badgeRedText, size: 19),
        title: const Text('Mark as Sold'),
      ),
    ),
    PopupMenuItem(
      value: 'edit',
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: const Icon(Icons.edit_outlined, size: 19),
        title: const Text('Edit Vehicle'),
      ),
    ),
    const PopupMenuDivider(),
    PopupMenuItem(
      value: 'delete',
      child: Text('Delete', style: TextStyle(color: colors.badgeRedText)),
    ),
  ];
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: active ? 'Remove from favourites' : 'Add to favourites',
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.9),
        foregroundColor: active ? const Color(0xFFE11D48) : AppColors.of(context).textSecondary,
        minimumSize: const Size(34, 34),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(
        active ? Icons.favorite : Icons.favorite_border,
        size: 20,
      ),
    );
  }
}

String? _photoUrl(String? photo) =>
    (photo?.startsWith('http') ?? false) ? photo : null;

/// Vehicle photo with graceful loading/error fallbacks. Renders the local
/// compressed copy when present and the cloud URL otherwise.
class VehiclePhoto extends StatelessWidget {
  const VehiclePhoto({super.key, this.path, this.url});

  final String? path;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    final url = this.url;
    final localPath = path?.trim() ?? '';
    if (localPath.isNotEmpty &&
        !localPath.startsWith('http') &&
        File(localPath).existsSync()) {
      return Image.file(
        File(localPath),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
      );
    }
    final remote = url?.trim();
    if (remote == null || remote.isEmpty) return const _PhotoPlaceholder();
    return Image.network(
      remote,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _PhotoPlaceholder(showIcon: false);
      },
      errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({this.showIcon = true});

  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3EFE6),
      alignment: Alignment.center,
      child: showIcon
          ? Icon(
              Icons.directions_car,
              size: 40,
              color: AppColors.of(context).textSecondary.withValues(alpha: 0.5),
            )
          : null,
    );
  }
}
