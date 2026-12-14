import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<ImageSource?> showImageSourceSheet(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
}

Future<XFile?> pickSingleImage(
  BuildContext context, {
  double maxWidth = 1600,
  int imageQuality = 85,
}) async {
  final source = await showImageSourceSheet(context);
  if (source == null) return null;
  return ImagePicker().pickImage(
    source: source,
    maxWidth: maxWidth,
    imageQuality: imageQuality,
  );
}

Future<List<XFile>> pickImages(
  BuildContext context, {
  double maxWidth = 1600,
  int imageQuality = 85,
}) async {
  final source = await showImageSourceSheet(context);
  if (source == null) return const [];
  final picker = ImagePicker();
  if (source == ImageSource.camera) {
    final one = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: maxWidth,
      imageQuality: imageQuality,
    );
    return one == null ? const [] : [one];
  }
  return picker.pickMultiImage(maxWidth: maxWidth, imageQuality: imageQuality);
}
