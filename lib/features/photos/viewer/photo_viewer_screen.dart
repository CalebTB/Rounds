import 'package:material_ui/material_ui.dart';

import '../shared/photo_places.dart';

/// One photo, full screen (V2PhotoOpen). Empty until photos-1 Part C
/// builds it.
class PhotoViewerScreen extends StatelessWidget {
  const PhotoViewerScreen({
    super.key,
    required this.eventId,
    required this.photoId,
    this.places,
  });

  final String eventId;

  /// The photo it opens on.
  final String photoId;

  /// Where the photos' tiles are on the screen under it, to open from and
  /// close back to; null when it wasn't opened from a tile.
  final PhotoPlaces? places;

  @override
  Widget build(BuildContext context) => const Scaffold();
}
