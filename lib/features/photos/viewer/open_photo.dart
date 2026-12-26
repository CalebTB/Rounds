import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../data/event_photo.dart';
import '../shared/photo_places.dart';

/// Opens [photo] full screen, among its event's photos, from its tile.
/// Every tile in an event's photos and the album opens through this:
/// `onTap: (tile) => openPhoto(tile, photo)`.
void openPhoto(BuildContext tile, EventPhoto photo) => unawaited(
  tile.push(
    AppRoutes.photo(eventId: photo.eventId, photoId: photo.id),
    extra: PhotoPlacesScope.maybeRead(tile),
  ),
);
