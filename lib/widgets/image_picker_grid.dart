import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_services.dart';

/// Pick images -> upload to Cloudinary -> returns URLs. First image = cover.
/// Works on Android and web.
class ImagePickerGrid extends StatefulWidget {
  final List<String> images;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool>? onUploadingChanged; // lets the form block Save while uploading
  final int maxImages;

  const ImagePickerGrid({
    super.key,
    required this.images,
    required this.onChanged,
    this.onUploadingChanged,
    this.maxImages = 8,
  });

  @override
  State<ImagePickerGrid> createState() => _ImagePickerGridState();
}

class _ImagePickerGridState extends State<ImagePickerGrid> {
  final _cloudinary = CloudinaryService();
  int _uploading = 0;

  void _setUploading(int n) {
    if (!mounted) return;
    setState(() => _uploading = n);
    widget.onUploadingChanged?.call(n > 0);
  }

  Future<void> _pick() async {
    final room = widget.maxImages - widget.images.length;
    if (room <= 0) return;

    final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
    if (picked.isEmpty) return;
    final files = picked.take(room).toList();

    _setUploading(files.length);
    final urls = List<String>.from(widget.images);
    final errors = <String>[];
    for (final f in files) {
      try {
        urls.add(await _cloudinary.uploadImage(f));
        if (mounted) widget.onChanged(List.unmodifiable(urls));
      } catch (e) {
        errors.add(f.name);
      }
      _setUploading(_uploading - 1);
    }
    if (errors.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: ${errors.join(', ')}. Check format (jpg/png/webp) and internet.')),
      );
    }
  }

  void _remove(int i) {
    // Note: the file stays in Cloudinary (deleting needs the API secret).
    final urls = List<String>.from(widget.images)..removeAt(i);
    widget.onChanged(urls);
  }

  void _makeCover(int i) {
    final urls = List<String>.from(widget.images);
    final url = urls.removeAt(i);
    urls.insert(0, url);
    widget.onChanged(urls);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < widget.images.length; i++)
          SizedBox(
            width: 110,
            height: 110,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CachedNetworkImage(
                      imageUrl: CloudinaryService.thumb(widget.images[i], width: 300),
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(color: scheme.surfaceContainerHighest),
                      errorWidget: (_, _, _) => const Icon(Icons.broken_image),
                    ),
                  ),
                ),
                if (i == 0)
                  Positioned(
                    left: 4,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: scheme.secondary, borderRadius: BorderRadius.circular(6)),
                      child: const Text('Cover', style: TextStyle(color: Colors.white, fontSize: 11)),
                    ),
                  ),
                Positioned(
                  right: 2,
                  top: 2,
                  child: _CircleButton(icon: Icons.close, tooltip: 'Remove', onTap: () => _remove(i)),
                ),
                if (i != 0)
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: _CircleButton(icon: Icons.star_outline, tooltip: 'Make cover', onTap: () => _makeCover(i)),
                  ),
              ],
            ),
          ),
        for (var i = 0; i < _uploading; i++)
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(child: CircularProgressIndicator()),
          ),
        if (widget.images.length + _uploading < widget.maxImages)
          InkWell(
            onTap: _uploading > 0 ? null : _pick,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                border: Border.all(color: scheme.outline),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [Icon(Icons.add_photo_alternate_outlined, size: 32), SizedBox(height: 4), Text('Add photos')],
              ),
            ),
          ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(4), child: Icon(icon, size: 16, color: Colors.white)),
      ),
    ),
  );
}