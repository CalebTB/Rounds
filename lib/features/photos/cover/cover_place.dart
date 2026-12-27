import 'package:material_ui/material_ui.dart';

/// Where an event's cover goes, at the top of its screen, for a photo made
/// its cover to fly to from full screen (Motion 59 · A photo becomes the
/// cover).
abstract interface class CoverPlace {
  /// Gets the top of the event ready under the open photo, with the room
  /// for its new cover there, and says where that is in the whole screen's
  /// coordinates; null when the event isn't there any more.
  Rect? makeReady();
}

/// Hands the photos under it the [place] of their event's cover. A photo
/// opened from anywhere else, such as the album, has none.
class CoverPlaceScope extends InheritedWidget {
  const CoverPlaceScope({super.key, required this.place, required super.child});

  final CoverPlace place;

  /// The nearest one, read once, for a tap.
  static CoverPlace? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CoverPlaceScope>()?.place;

  @override
  bool updateShouldNotify(CoverPlaceScope old) => place != old.place;
}
