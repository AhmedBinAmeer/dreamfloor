import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Gets a picture from the camera or gallery, already made small.
class AvatarPicker {
  final _picker = ImagePicker();

  /// Null if the user went back without choosing.
  Future<Uint8List?> pick({required bool fromCamera}) async {
    // The size and quality limits keep the JPEG far below 100 KB.
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 70,
    );
    return file?.readAsBytes();
  }
}
