import 'package:material_ui/material_ui.dart';

/// Where each photo's tile is on screen, so a photo can open out of its
/// tile and close back into the tile of whichever photo it was swiped to
/// (Motion 53).
class PhotoPlaces {
  final _tiles = <String, BuildContext>{};

  /// Where the tile of the photo [photoId] is, in the whole screen's
  /// coordinates, or null while it has none, such as one scrolled away.
  Rect? of(String photoId) {
    final tile = _tiles[photoId];
    if (tile == null || !tile.mounted) return null;
    final box = tile.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// `EventPhotoTile` says where it is with this.
  void put(String photoId, BuildContext tile) => _tiles[photoId] = tile;

  void drop(String photoId, BuildContext tile) {
    if (_tiles[photoId] == tile) _tiles.remove(photoId);
  }
}

/// Keeps the [PhotoPlaces] of the `EventPhotoTile`s under it. Put one
/// round each screen's photos: the album and an event's Photos page can
/// both be open, each with a tile for the same photo.
class PhotoPlacesScope extends StatefulWidget {
  const PhotoPlacesScope({super.key, required this.child});

  final Widget child;

  /// The nearest scope's places, or null with none.
  static PhotoPlaces? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Places>()?.places;

  /// The same, read once, for a tap.
  static PhotoPlaces? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Places>()?.places;

  @override
  State<PhotoPlacesScope> createState() => _PhotoPlacesScopeState();
}

class _PhotoPlacesScopeState extends State<PhotoPlacesScope> {
  final _places = PhotoPlaces();

  @override
  Widget build(BuildContext context) =>
      _Places(places: _places, child: widget.child);
}

class _Places extends InheritedWidget {
  const _Places({required this.places, required super.child});

  final PhotoPlaces places;

  @override
  bool updateShouldNotify(_Places old) => places != old.places;
}
