import 'dart:io';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

enum VehiclePhotoSource { localFile, network, none }

/// Renders a vehicle image from the Supabase-hosted copy when one exists,
/// falling back to the device-local file only when there is no cloud URL.
///
/// Photos are shown straight from the cloud ([url]) so nothing extra is kept
/// in local storage; [path] is only a fallback for photos that have not been
/// uploaded yet or when the device is offline.
class VehiclePhoto extends StatelessWidget {
  const VehiclePhoto({
    super.key,
    this.path,
    this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final String? path;
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final (source, value) = resolveSource(path: path, url: url);
    Widget child;
    if (source == VehiclePhotoSource.localFile) {
      child = Image.file(
        File(value!),
        fit: fit,
        errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
      );
    } else if (source == VehiclePhotoSource.network) {
      child = Image.network(
        value!,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const _PhotoPlaceholder(showIcon: false);
        },
        errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
      );
    } else {
      child = const _PhotoPlaceholder();
    }

    if (width != null || height != null) {
      return SizedBox(width: width, height: height, child: child);
    }
    return child;
  }

  /// Decides which source to render: the cloud URL when present,
  /// otherwise the device-local file when it really exists, otherwise
  /// nothing.
  static (VehiclePhotoSource, String?) resolveSource({
    String? path,
    String? url,
  }) {
    final remote = (url?.trim().isNotEmpty ?? false) ? url!.trim() : null;
    if (remote != null) return (VehiclePhotoSource.network, remote);
    final local = path?.trim() ?? '';
    if (local.isNotEmpty &&
        !local.startsWith('http') &&
        File(local).existsSync()) {
      return (VehiclePhotoSource.localFile, local);
    }
    if (local.startsWith('http')) {
      return (VehiclePhotoSource.network, local);
    }
    return (VehiclePhotoSource.none, null);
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
