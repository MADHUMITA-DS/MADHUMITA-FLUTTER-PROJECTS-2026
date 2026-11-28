import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class PickedImage {
  final String path;
  final Uint8List bytes;

  const PickedImage({required this.path, required this.bytes});
}

class ImageService {
  static final ImagePicker _picker = ImagePicker();

  static Future<PickedImage?> pickImage({bool fromCamera = false}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        return PickedImage(path: image.path, bytes: bytes);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}