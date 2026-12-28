import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../cover/cover_mark.dart';
import '../cover/event_covers.dart';
import '../data/photo_upload.dart';
import '../shared/event_photo_tile.dart';
import '../shared/photo_tile.dart';
import '../shared/photo_tile_veil.dart';
import '../viewer/open_photo.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_photo_adding.dart';
import 'event_photo_entries.dart';
import 'photo_ring.dart';

/// One tile of an event's Photos page (V2PhotosAll): a photo everyone
/// sees, which opens full screen, or one from this phone on its way.
///
/// On its way (V2PhotosUploading, Motion 54) it is dimmed under a ring
/// that fills as it goes: made smaller, on its way, up. The ring fills by
/// step, since how far one photo has got isn't known. When it is up the
/// dimming lifts in `durationFast` and the tile is the photo, in the same
/// place, with the same picture. Waiting for the phone to be back online
/// it shows a clock instead (V2PhotosOffline).
///
/// One that failed keeps its place under a round `danger` button
/// (V2PhotosFailed): a tap tries it again, or takes it away when it can
/// never go.
class EventPhotoEntryTile extends ConsumerStatefulWidget {
  const EventPhotoEntryTile({
    super.key,
    required this.entry,
    required this.online,
    required this.label,
    required this.onFailedTap,
    this.marksCover = false,
  });

  final EventPhotoEntry entry;

  /// Whether the phone is online.
  final bool online;

  /// What a screen reader says for the photo once everyone sees it.
  final String label;

  /// A tap on a failed photo, given its upload's key.
  final ValueChanged<String> onFailedTap;

  /// Whether the event's cover says so on its tile (`CoverMark`).
  final bool marksCover;

  @override
  ConsumerState<EventPhotoEntryTile> createState() =>
      _EventPhotoEntryTileState();
}

class _EventPhotoEntryTileState extends ConsumerState<EventPhotoEntryTile>
    with SingleTickerProviderStateMixin {
  /// The dimming over a photo on its way: all there until it is up.
  late final AnimationController _veil = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    value: widget.entry.upload == null ? 0 : 1,
    animationBehavior: ReduceMotion.behavior,
  );

  @override
  void didUpdateWidget(EventPhotoEntryTile old) {
    super.didUpdateWidget(old);
    final going = widget.entry.upload != null;
    if (going == (old.entry.upload != null)) return;
    if (going) {
      _veil.value = 1;
    } else {
      _veil.reverse();
    }
  }

  @override
  void dispose() {
    _veil.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final photo = entry.photo;
    final strings = AppLocalizations.of(context);
    final cover = photo != null && widget.marksCover
        ? CoverMark(photo: photo)
        : null;
    final isCover =
        cover != null &&
        ref.watch(
          eventCoverProvider(
            photo!.eventId,
          ).select((cover) => cover.photoId == photo.id),
        );
    final label = isCover
        ? '${widget.label}. ${strings.eventCoverIs}'
        : widget.label;
    if (!entry.fromThisPhone && photo != null) {
      return EventPhotoTile(
        photo: photo,
        radius: 0,
        semanticLabel: label,
        onTap: (tile) => openPhoto(tile, photo),
        over: cover,
      );
    }
    final c = context.colors;
    final upload = entry.upload;
    final preview = entry.preview;
    final failed = upload?.step == PhotoUploadStep.failed;
    final waitsForSignal =
        upload?.step == PhotoUploadStep.waiting && !widget.online;
    final Widget mark;
    if (failed) {
      final again = canTryAgain(upload!.failure);
      mark = SizedBox.fromSize(
        size: const Size.square(AppSizes.iconButton),
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.danger, shape: BoxShape.circle),
          child: Center(
            child: AppIcon(
              again ? AppIcons.retry : AppIcons.close,
              size: AppSizes.iconSm,
              color: c.onDanger,
            ),
          ),
        ),
      );
    } else if (waitsForSignal) {
      mark = AppIcon(
        AppIcons.clock,
        size: PhotoAmounts.emptyIcon,
        color: c.onPlum,
      );
    } else {
      mark = PhotoRing(
        filled: switch (upload?.step) {
          PhotoUploadStep.waiting || PhotoUploadStep.failed => 0,
          PhotoUploadStep.shrinking => EventPagesAmounts.ringShrinking,
          PhotoUploadStep.uploading => EventPagesAmounts.ringUploading,
          null => EventPagesAmounts.ringLanded,
        },
        ink: c.onPlum,
        across: PhotoAmounts.uploadRing,
        stroke: PhotoAmounts.uploadRingStroke,
        rest: PhotoAmounts.uploadRingRest,
      );
    }
    final veil = FadeTransition(
      opacity: _veil,
      child: PhotoTileVeil(child: mark),
    );
    if (photo != null) {
      // Everyone sees it now. Its small copy from this phone stays on
      // top, so the picture never blinks while the same one is fetched.
      return EventPhotoTile(
        photo: photo,
        radius: 0,
        semanticLabel: label,
        onTap: (tile) => openPhoto(tile, photo),
        over: Stack(
          fit: StackFit.expand,
          children: [
            if (preview != null)
              Image.memory(
                preview,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                // The photo itself shows under it.
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ?cover,
            veil,
          ],
        ),
      );
    }
    return PhotoTile(
      image: preview == null ? null : MemoryImage(preview),
      radius: 0,
      over: veil,
      onTap: failed ? () => widget.onFailedTap(upload!.key) : null,
      semanticLabel: failed
          ? '${strings.photosEventFailed(1)}. ${canTryAgain(upload!.failure) ? strings.photosEventTryAgain : strings.photosEventRemoveFailed}'
          : waitsForSignal
          ? strings.photosEventWaiting
          : upload == null
          ? widget.label
          : strings.photosEventUploading,
    );
  }
}
