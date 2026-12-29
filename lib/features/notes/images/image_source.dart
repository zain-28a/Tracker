import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'image_intake.dart';

/// Lets the user choose pictures on their device.
abstract interface class NoteImageSource {
  /// The source in use. Tests put another in its place.
  static NoteImageSource current = const SystemImageSource();

  /// The files chosen; none when the user cancels.
  Future<List<Uint8List>> pick();
}

/// The system's own photo picker, or the browser's choice of files. The app
/// sees only what was chosen and needs no permission.
class SystemImageSource implements NoteImageSource {
  /// Creates the source.
  const SystemImageSource();

  @override
  Future<List<Uint8List>> pick() async {
    final platform = ImagePickerPlatform.instance;
    // Below Android 13 the plugin would open the old chooser otherwise.
    if (platform is ImagePickerAndroid) platform.useAndroidPhotoPicker = true;
    final files = await ImagePicker().pickMultiImage(
      maxWidth: ImageIntake.maxSide.toDouble(),
      maxHeight: ImageIntake.maxSide.toDouble(),
      imageQuality: ImageIntake.quality,
      limit: ImageIntake.maxAtOnce,
      requestFullMetadata: false,
    );
    return <Uint8List>[
      // Not every system keeps to the limit.
      for (final file in files.take(ImageIntake.maxAtOnce)) await file.readAsBytes(),
    ];
  }
}
