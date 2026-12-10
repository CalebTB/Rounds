import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/crew/crew_providers.dart';
import '../auth/auth_providers.dart';
import '../ids/id_maker_provider.dart';
import '../setup/setup_gate.dart';
import '../state/no_retry.dart';
import 'image_picker_photo_picker.dart';
import 'photo_link_renewal.dart';
import 'photo_picker.dart';
import 'profile_photo_paths.dart';
import 'profile_photo_store.dart';
import 'supabase_profile_photo_paths.dart';
import 'supabase_profile_photo_store.dart';

/// The phone's own camera and photo picker.
final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => ImagePickerPhotoPicker(),
);

/// Profile photos in Storage (Sprint 11). Tests override it.
final profilePhotoStoreProvider = Provider<ProfilePhotoStore>(
  (ref) => SupabaseProfilePhotoStore(
    Supabase.instance.client,
    ref.watch(idMakerProvider),
  ),
);

/// Where the profile photo paths are read from.
final profilePhotoPathsReaderProvider = Provider<ProfilePhotoPaths>(
  (ref) => SupabaseProfilePhotoPaths(Supabase.instance.client),
);

/// The photo path of everyone the signed-in person can read (themself and
/// their active crewmates), by person id; someone with no photo is absent.
/// Invalidate it after saving a photo, so every face shows the new one.
///
/// Read again when someone else signs in and each time their crew is read
/// again, so a crewmate's new photo shows once the crew is refreshed. A
/// failed read is no photos: every face shows its initial, never an error.
final profilePhotoPathsProvider = FutureProvider<Map<String, String>>((
  ref,
) async {
  ref.watch(signedInPersonProvider.select((person) => person.value?.id));
  final groupId = ref.watch(currentGroupIdProvider);
  if (groupId != null) {
    ref.watch(crewGroupProvider(groupId).select((group) => group.value));
  }
  try {
    return await ref.watch(profilePhotoPathsReaderProvider).read();
  } on Exception {
    return const {};
  }
}, retry: noAutomaticRetry);

/// A link to the profile photo at a path, kept for as long as the app
/// runs, so every face of one photo loads from one link. A new photo has a
/// new path, so it gets a new link. The link is made again when the app
/// comes back after [photoLinkRenewAfter] (`photoLinkRenewalProvider`),
/// before it runs out.
final profilePhotoLinkProvider = FutureProvider.family<Uri, String>((
  ref,
  path,
) {
  ref.watch(photoLinkRenewalProvider);
  return ref.watch(profilePhotoStoreProvider).link(path);
}, retry: noAutomaticRetry);
