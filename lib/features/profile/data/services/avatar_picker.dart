import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// The learner has not allowed the app to read their photos.
class PhotoAccessDeniedException implements Exception {
  const PhotoAccessDeniedException();

  @override
  String toString() => 'Access to photos was denied';
}

/// Lets the learner choose a photo for their avatar.
abstract class AvatarPicker {
  /// The path of the chosen image, or null if they backed out.
  ///
  /// Throws [PhotoAccessDeniedException] when photo access is switched off.
  Future<String?> pick();
}

/// Picks from the photo library through the system picker, which on current
/// iOS and Android runs outside the app and needs no permission of its own.
/// Where access is refused anyway, that is reported as
/// [PhotoAccessDeniedException] so the screen can point to Settings.
class GalleryAvatarPicker implements AvatarPicker {
  final ImagePicker _picker;

  GalleryAvatarPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  /// An avatar is shown at a hundred-odd points; a phone photo of several
  /// megabytes would only make the upload slow and risk the server's size cap.
  static const double maxSide = 1024;
  static const int quality = 85;

  @override
  Future<String?> pick() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: quality,
        // The picture is re-encoded here anyway. Asking for the original's
        // metadata is what makes iOS demand full Photos access, and the
        // permission prompt that goes with it, for nothing we use.
        requestFullMetadata: false,
      );
      return file?.path;
    } on PlatformException catch (e) {
      // `photo_access_denied` from iOS; other platforms word it alike.
      if (e.code.contains('access_denied')) {
        throw const PhotoAccessDeniedException();
      }
      rethrow;
    }
  }
}
