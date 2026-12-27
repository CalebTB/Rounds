import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../data/photo_reads.dart';
import '../shared/photo_places.dart';
import 'keep_dark.dart';
import 'photo_opening.dart';
import 'photo_viewer_view.dart';
import 'photo_viewer_waiting.dart';

/// One photo, full screen, among its event's photos (V2PhotoOpen), dark
/// in both modes. It reads the event's photos, keeps them current while
/// it is open, and hands them to [PhotoViewerView].
///
/// Opened from a tile ([opening]) it shows that photo at once, while the
/// others are read. Opened by its path alone it waits for them
/// ([PhotoViewerWaiting]).
class PhotoViewerScreen extends ConsumerWidget {
  const PhotoViewerScreen({
    super.key,
    required this.eventId,
    required this.photoId,
    this.opening,
  });

  final String eventId;

  /// The photo it opens on.
  final String photoId;

  /// What the tile it was opened from handed over; null when it wasn't
  /// opened from a tile.
  final PhotoOpening? opening;

  /// Where the photos' tiles are on the screen under it, to open from and
  /// close back to; null when it wasn't opened from a tile.
  PhotoPlaces? get places => opening?.places;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(liveEventPhotosProvider(eventId));
    final read = ref.watch(eventPhotosProvider(eventId));
    final opened = opening?.photo;
    final photos = read.value ?? (opened == null ? null : [opened]);
    // A tile's empty ground on the screen under, in that screen's theme.
    final tileGround = context.colors.fill;
    return KeepDark(
      // The words' own ground, which a screen's scaffold gives elsewhere;
      // see-through, so the screen under shows as the photo comes and goes.
      child: Material(
        type: MaterialType.transparency,
        child: photos == null
            ? PhotoViewerWaiting(
                failed: read.hasError && !read.isLoading,
                retrying: read.hasError && read.isLoading,
                onRetry: () => ref.invalidate(eventPhotosProvider(eventId)),
                onClose: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.home),
              )
            : PhotoViewerView(
                eventId: eventId,
                photos: photos,
                listed: read.hasValue,
                startId: photoId,
                places: opening?.places,
                coverPlace: opening?.coverPlace,
                tileGround: tileGround,
              ),
      ),
    );
  }
}
