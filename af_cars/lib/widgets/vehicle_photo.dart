import 'dart:io';

import 'package:flutter/material.dart';

import '../core/supabase/supabase_options.dart';
import '../core/theme/app_theme.dart';
import '../services/photo_upload_service.dart';

enum VehiclePhotoSource { localFile, network, none }

/// Renders a vehicle image from the Supabase-hosted copy when one exists,
/// falling back to the device-local file only when there is no cloud URL.
///
/// Photos are shown straight from the cloud ([url]) so nothing extra is kept
/// in local storage; [path] is only a fallback for photos that have not been
/// uploaded yet or when the device is offline. For Supabase Storage URLs the
/// widget falls back to an authenticated download (cached on disk) when the
/// plain public URL cannot load, so private buckets still display.
class VehiclePhoto extends StatefulWidget {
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
  State<VehiclePhoto> createState() => _VehiclePhotoState();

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

class _VehiclePhotoState extends State<VehiclePhoto> {
  String? _localPath;
  String? _networkUrl;
  bool _authFallbackTried = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(VehiclePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.url != widget.url) {
      _resolve();
    }
  }

  void _resolve() {
    _authFallbackTried = false;
    final (source, value) = VehiclePhoto.resolveSource(
      path: widget.path,
      url: widget.url,
    );
    if (source == VehiclePhotoSource.localFile) {
      _localPath = value;
      _networkUrl = null;
    } else if (source == VehiclePhotoSource.network) {
      _localPath = null;
      _networkUrl = value;
    } else {
      _localPath = null;
      _networkUrl = null;
    }
  }

  Future<void> _tryAuthenticatedDownload(String url) async {
    final cached = await PhotoUploadService.ensureLocalCopy(url);
    if (mounted && cached != null) {
      setState(() => _localPath = cached);
    }
  }

  void _onNetworkError(String url) {
    if (_authFallbackTried) return;
    _authFallbackTried = true;
    if (!url.startsWith(AppSupabaseOptions.projectUrl)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tryAuthenticatedDownload(url);
    });
  }

  @override
  Widget build(BuildContext context) {
    final localPath = _localPath;
    final networkUrl = _networkUrl;
    Widget child;
    if (localPath != null && localPath.isNotEmpty) {
      child = Image.file(
        File(localPath),
        fit: widget.fit,
        errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
      );
    } else if (networkUrl != null && networkUrl.isNotEmpty) {
      child = Image.network(
        networkUrl,
        fit: widget.fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const _PhotoPlaceholder(showIcon: false);
        },
        errorBuilder: (_, _, _) {
          _onNetworkError(networkUrl);
          return const _PhotoPlaceholder();
        },
      );
    } else {
      child = const _PhotoPlaceholder();
    }

    if (widget.width != null || widget.height != null) {
      return SizedBox(width: widget.width, height: widget.height, child: child);
    }
    return child;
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
