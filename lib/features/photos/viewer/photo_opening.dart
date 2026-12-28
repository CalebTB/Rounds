import 'package:flutter/foundation.dart';

import '../data/event_photo.dart';
import '../cover/cover_place.dart';
import '../shared/photo_places.dart';

/// What a tapped tile hands the open photo (`openPhoto`): the photo
/// itself, so it shows at once while its event's photos are read, and
/// where the tiles are, to open from and close back to (Motion 53).
@immutable
class PhotoOpening {
  const PhotoOpening({required this.photo, this.places, this.coverPlace});

  final EventPhoto photo;

  /// Null when the tile has no `PhotoPlacesScope` round it: the photo
  /// then fades in and out where it is.
  final PhotoPlaces? places;

  /// Where the event's cover goes on the screen the tile is on, for the
  /// photo to fly to once it is made the cover (Motion 59); null in the
  /// album.
  final CoverPlace? coverPlace;
}

/// Why the open photo closed by itself, for the screen under it to say
/// (V2PhotoRemoved, V2PhotoReported, V2PhotoGone, V2CoverRemoved). Closed by hand it
/// leaves with nothing.
enum PhotoLeft {
  /// The person removed it.
  removed,

  /// The person reported it, so it is hidden for them.
  reported,

  /// Someone else removed it while it was open.
  gone,

  /// The host made it the event's cover from where the cover doesn't show,
  /// such as the album (photos-2). On the event itself the photo flies to
  /// its top, and nothing needs saying.
  madeCover,

  /// The host stopped using it as the cover (V2CoverRemoved), and it is
  /// still one of the event's photos, or it went with the cover.
  coverOffStays,
  coverOff,
}
