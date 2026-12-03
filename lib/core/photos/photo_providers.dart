import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_picker_photo_picker.dart';
import 'photo_picker.dart';
import 'profile_photo_store.dart';

/// The phone's own camera and photo picker.
final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => ImagePickerPhotoPicker(),
);

/// Profile photos in Storage (Sprint 11). Its builder sets the Supabase
/// store here; tests override it.
final profilePhotoStoreProvider = Provider<ProfilePhotoStore>(
  (ref) => throw UnimplementedError('Sprint 11: the profile photo store'),
);

/// The photo path of everyone the signed-in person can read (themself and
/// their active crewmates), by person id; someone with no photo is absent.
/// Invalidate it after saving a photo, so every face shows the new one.
final profilePhotoPathsProvider = FutureProvider<Map<String, String>>(
  (ref) => throw UnimplementedError('Sprint 11: the profile photo paths'),
);
