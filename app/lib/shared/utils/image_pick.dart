import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../../network/api_client.dart';

/// Max upload size accepted by the API (jpg/png/webp ≤ 4MB).
const maxImageBytes = 4 * 1024 * 1024;

/// Picks an image (camera or gallery on mobile, file picker on web) and
/// returns it as bytes ready for multipart upload.
Future<UploadFile?> pickImageFile(BuildContext context, {bool allowCamera = true}) async {
  final l = context.l10n;
  var source = ImageSource.gallery;
  if (!kIsWeb && allowCamera) {
    final chosen = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l.camera),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l.gallery),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (chosen == null) return null;
    source = chosen;
  }
  final file = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 82);
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > maxImageBytes) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.imageTooLarge)));
    }
    return null;
  }
  final name = file.name.isEmpty ? 'image.jpg' : file.name;
  return UploadFile(bytes: bytes, filename: name);
}
