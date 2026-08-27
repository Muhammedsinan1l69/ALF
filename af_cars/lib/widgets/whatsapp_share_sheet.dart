import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/whatsapp_service.dart';
import 'vehicle_photo.dart';
import 'whatsapp_icon.dart';

/// Shows the WhatsApp / WhatsApp Business picker with an optional "include
/// car photo" toggle, then launches the selected app with [message] (and the
/// photo as its caption when enabled).
Future<void> showWhatsAppShareFlow(
  BuildContext context, {
  required String phone,
  required String message,
  String? photoPath,
  String? photoUrl,
  String title = 'Share on WhatsApp',
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _WhatsAppShareSheet(
      phone: phone,
      message: message,
      photoPath: photoPath,
      photoUrl: photoUrl,
      title: title,
    ),
  );
}

class _WhatsAppShareSheet extends StatefulWidget {
  const _WhatsAppShareSheet({
    required this.phone,
    required this.message,
    required this.photoPath,
    required this.photoUrl,
    required this.title,
  });

  final String phone;
  final String message;
  final String? photoPath;
  final String? photoUrl;
  final String title;

  @override
  State<_WhatsAppShareSheet> createState() => _WhatsAppShareSheetState();
}

class _WhatsAppShareSheetState extends State<_WhatsAppShareSheet> {
  bool _includePhoto = true;
  bool _photoChecking = true;
  String? _resolvedPhotoPath;

  @override
  void initState() {
    super.initState();
    _resolvePhoto();
  }

  /// Resolves the photo to a real file on disk (local copy, or the cloud
  /// copy downloaded to a temp file) so the preview and the "include photo"
  /// toggle reflect what WhatsApp will actually attach.
  Future<void> _resolvePhoto() async {
    final resolved = await WhatsAppService.resolvePhotoPath(
      photoPath: widget.photoPath,
      photoUrl: widget.photoUrl,
    );
    if (!mounted) return;
    setState(() {
      _resolvedPhotoPath = resolved;
      _photoChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final hasLocalPhoto = _resolvedPhotoPath != null;
    final photoRequested =
        (widget.photoPath?.isNotEmpty ?? false) ||
        (widget.photoUrl?.isNotEmpty ?? false);
    final hasPhoto = hasLocalPhoto ||
        (_photoChecking && photoRequested) ||
        (widget.photoUrl?.isNotEmpty ?? false);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'To: ${widget.phone}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasPhoto) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: VehiclePhoto(
                          path: _resolvedPhotoPath,
                          url: widget.photoUrl,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      widget.message,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_photoChecking && photoRequested) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Preparing car photo…',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ] else if (hasLocalPhoto) ...[
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _includePhoto,
                onChanged: (value) =>
                    setState(() => _includePhoto = value ?? true),
                title: const Text('Include car photo'),
                subtitle: const Text(
                  'The photo is sent together with the car details.',
                ),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
              ),
            ] else if (photoRequested) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.badgeOrangeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Photo unavailable right now — sending the details only.',
                  style: TextStyle(
                    color: colors.badgeOrangeText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _launch(WhatsAppApp.whatsApp),
                style: FilledButton.styleFrom(
                  backgroundColor: WhatsAppIcon.whatsappGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const WhatsAppIcon(size: 20),
                label: const Text('WhatsApp'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _launch(WhatsAppApp.whatsAppBusiness),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF075E54),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const WhatsAppIcon(
                  size: 20,
                  color: WhatsAppIcon.whatsappGreen,
                ),
                label: const Text('WhatsApp Business'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launch(WhatsAppApp app) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final ok = await WhatsAppService.sendMessage(
      widget.phone,
      widget.message,
      photoPath: _includePhoto ? _resolvedPhotoPath : null,
      photoUrl: null,
      app: app,
    );
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp is not installed on this device. Open the message '
            'from the browser instead.',
          ),
        ),
      );
    }
  }
}
