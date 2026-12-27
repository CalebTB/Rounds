import 'package:flutter/foundation.dart';

import '../data/event_photo.dart';
import '../shared/photo_places.dart';

/// What a tapped tile hands the open photo (`openPhoto`): the photo
/// itself, so it shows at once while its event's photos are read, and
/// where the tiles are, to open from and close back to (Motion 53).
@immutable
class PhotoOpening {
  const PhotoOpening({required this.photo, this.places});

  final EventPhoto photo;

  /// Null when the tile has no `PhotoPlacesScope` round it: the photo
  /// then fades in and out where it is.
  final PhotoPlaces? places;
}

/// Why the open photo closed by itself, for the screen under it to say
/// (V2PhotoRemoved, V2PhotoReported, V2PhotoGone). Closed by hand it
/// leaves with nothing.
enum PhotoLeft {
  /// The person removed it.
  removed,

  /// The person reported it, so it is hidden for them.
  reported,

  /// Someone else removed it while it was open.
  gone,
}
