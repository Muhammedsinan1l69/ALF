import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';
import '../mock/seed_data.dart';

/// Multi-photo picker grid (max [maxPhotos]) with delete and add tiles.
class PhotoPickerGrid extends StatefulWidget {
  const PhotoPickerGrid({
    super.key,
    required this.photos,
    required this.onChanged,
    this.maxPhotos = 10,
  });

  final List<String> photos;
  final ValueChanged<List<String>> onChanged;
  final int maxPhotos;

  @override
  State<PhotoPickerGrid> createState() => _PhotoPickerGridState();
}

class _PhotoPickerGridState extends State<PhotoPickerGrid> {
  late List<String> _photos = List.of(widget.photos);

  void _commit(List<String> next) {
    setState(() => _photos = next);
    widget.onChanged(next);
  }

  Future<void> _addPhotos() async {
    final remaining = widget.maxPhotos - _photos.length;
    if (remaining <= 0) return;
    try {
      final picked = await ImagePicker().pickMultiImage(imageQuality: 80);
      final next = [
        ..._photos,
        ...picked.map((f) => f.path).take(remaining),
      ];
      _commit(next);
    } catch (error) {
      debugPrint('Photo picker unavailable, using sample: $error');
      _commit([..._photos, MockSeedData.fallbackPhoto]);
    }
  }

  void _remove(int index) {
    _commit([..._photos]..removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = _photos.length < widget.maxPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (var i = 0; i < _photos.length; i++)
              _PhotoTile(
                path: _photos[i],
                onDelete: () => _remove(i),
              ),
            if (canAdd)
              _AddPhotoTile(
                remaining: widget.maxPhotos - _photos.length,
                onTap: _addPhotos,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${_photos.length}/${widget.maxPhotos} photos added',
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.path, required this.onDelete});

  final String path;
  final VoidCallback onDelete;

  bool get _isNetwork => path.startsWith('http');

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _isNetwork
              ? Image.network(path, fit: BoxFit.cover)
              : Image.file(File(path), fit: BoxFit.cover),
        ),
        Positioned(
          top: 5,
          right: 5,
          child: GestureDetector(
            onTap: onDelete,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Color(0xCC000000),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 15, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.remaining, required this.onTap});

  final int remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.of(context).primaryLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.of(context).primary.withValues(alpha: 0.55),
            width: 1.2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              color: AppColors.of(context).primaryHover,
              size: 26,
            ),
            const SizedBox(height: 6),
            Text(
              'Add Photo',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.of(context).primaryHover,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$remaining left',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.of(context).textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
