import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_picker_photo_picker.dart';
import 'photo_picker.dart';

/// The phone's own camera and photo picker.
final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => ImagePickerPhotoPicker(),
);
