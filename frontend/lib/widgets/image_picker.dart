// Reusable image picker that lets users choose gallery or camera input.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:socialu/theme/app_theme.dart';

/// Interactive profile avatar that uploads a camera or gallery selection.
class ImagePickerWidget extends StatefulWidget {
  final String? imageUrl;
  final Future<void> Function(XFile image)? onPicked;
  final String? userName;

  const ImagePickerWidget({
    super.key,
    this.imageUrl,
    this.onPicked,
    this.userName,
  });

  @override
  State<ImagePickerWidget> createState() => _ImagePickerWidgetState();
}

/// Manages source selection, local preview bytes, and upload progress.
class _ImagePickerWidgetState extends State<ImagePickerWidget> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _previewBytes;
  bool _isPicking = false;

  /// Shows available image sources before opening the platform picker.
  Future<ImageSource?> _chooseImageSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.of(sheetContext).pop(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.of(sheetContext).pop(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// Picks and uploads an image before presenting the successful local preview.
  Future<void> _pickImage() async {
    if (_isPicking) return;

    // Ask the user for gallery or camera before invoking the platform picker.
    final source = await _chooseImageSource();

    if (source == null || !mounted) return;

    setState(() => _isPicking = true);

    try {
      // The selected source can be gallery or camera depending on the chooser.
      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      // Upload once, then update the local preview when the widget is still active.
      await widget.onPicked?.call(pickedFile);

      if (!mounted) return;

      setState(() {
        _previewBytes = bytes;
      });
    } catch (e) {
      debugPrint('Could not pick/upload profile image: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update profile picture')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Avatar controls use theme colors so Profile looks correct in both modes.
    final hasNetworkImage =
        widget.imageUrl != null && widget.imageUrl!.trim().isNotEmpty;

    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: 56,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: ClipOval(
              child: SizedBox(
                width: 112,
                height: 112,
                child: _previewBytes != null
                    ? Image.memory(_previewBytes!, fit: BoxFit.cover)
                    : hasNetworkImage
                    ? Image.network(
                        widget.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _placeholderIcon();
                        },
                      )
                    : _placeholderIcon(),
              ),
            ),
          ),
          if (_isPicking)
            const CircleAvatar(
              radius: 56,
              backgroundColor: Colors.black45,
              child: CircularProgressIndicator(color: Colors.white),
            ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: context.appSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.camera_alt,
                size: 18,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Renders an initial while a profile image is unavailable.
  Widget _placeholderIcon() {
    final letter = (widget.userName ?? '').isNotEmpty
        ? widget.userName![0].toUpperCase()
        : '?';
    return Center(
      child: Text(
        letter,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onPrimary,
          fontSize: 48,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
