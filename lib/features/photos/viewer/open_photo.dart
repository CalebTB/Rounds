import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../cover/cover_place.dart';
import '../data/event_photo.dart';
import '../shared/photo_places.dart';
import 'photo_opening.dart';

/// Opens [photo] full screen, among its event's photos, from its tile.
/// Every tile in an event's photos and the album opens through this:
/// `onTap: (tile) => openPhoto(tile, photo)`.
///
/// When the photo closes by itself, removed, reported or gone, the screen
/// the tile is on says so in its toast (V2PhotoRemoved, V2PhotoReported,
/// V2PhotoGone), as it does what became of the cover (V2CoverRemoved).
void openPhoto(BuildContext tile, EventPhoto photo) =>
    unawaited(_open(tile, photo));

Future<void> _open(BuildContext tile, EventPhoto photo) async {
  // The words and the toasts outlive the tile, which goes with its photo.
  final strings = AppLocalizations.of(tile);
  final toasts = ToastHost.maybeOf(tile);
  final left = await tile.push<PhotoLeft>(
    AppRoutes.photo(eventId: photo.eventId, photoId: photo.id),
    extra: PhotoOpening(
      photo: photo,
      places: PhotoPlacesScope.maybeRead(tile),
      coverPlace: CoverPlaceScope.maybeRead(tile),
    ),
  );
  final words = switch (left) {
    PhotoLeft.removed => strings.photoOpenRemovedToast,
    PhotoLeft.reported => strings.photoOpenReportedToast,
    PhotoLeft.gone => strings.photoOpenGoneToast,
    PhotoLeft.madeCover => strings.eventCoverMade,
    PhotoLeft.coverOffStays => strings.eventCoverRemovedStays,
    PhotoLeft.coverOff => strings.eventCoverRemoved,
    null => null,
  };
  if (words != null) toasts?.show(AppToastMessage.confirm(words));
}
