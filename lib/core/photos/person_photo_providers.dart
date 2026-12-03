import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'photo_providers.dart';

/// Turns a photo's link into the image a face loads. The phone loads it
/// from the network; tests give an image of their own.
final photoImageMakerProvider = Provider<ImageProvider Function(Uri link)>(
  (ref) =>
      (link) => NetworkImage(link.toString()),
);

/// A person's profile photo, by their id: null while there is none, while
/// the paths or the photo's link are being read, and when either can't be
/// read, so the face shows its initial until the photo can load.
final personPhotoProvider = Provider.autoDispose.family<ImageProvider?, String>(
  (ref, personId) {
    final path = ref.watch(
      profilePhotoPathsProvider.select((paths) => paths.value?[personId]),
    );
    if (path == null) return null;
    final link = ref.watch(profilePhotoLinkProvider(path)).value;
    if (link == null) return null;
    return ref.watch(photoImageMakerProvider)(link);
  },
);
