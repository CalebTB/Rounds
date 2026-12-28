import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/photos/photo_picker.dart';
import '../../../core/photos/photo_providers.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../birthday/chip_in/chip_in_form_route.dart';
import '../../events/event_detail.dart';
import '../../events/events_providers.dart';
import '../data/event_photo.dart';
import '../data/event_photo_failure.dart';
import '../data/photo_reads.dart';
import '../data/photo_shrinker.dart';
import '../data/photo_uploads.dart';
import '../data/photos_pass.dart';
import 'cover_pick_screen.dart';
import 'event_covers.dart';

/// Lets the host pick [eventId]'s cover, from wherever a cover is set: the
/// Event cover row of the edit event screen, the host's menu on the event,
/// and a past event's menu (V2EditCovered, V2EventMenuUpcoming,
/// V2EventMenuPast).
///
/// - Once the event is over and has photos, one of them is picked from the
///   grid of them all (V2CoverPick).
/// - An event with no cover goes straight to the phone's own photo library
///   (V2CoverPhone).
/// - One that has a cover gets the menu first, to change or remove it
///   (V2CoverChange, V2FreeCoverChange).
///
/// "Use a photo from this event" shows only where the event has photos to
/// use, so a group without Rounds+ sees nothing of it.
///
/// Picking a picture is the whole step (Motion 62): it goes up as it is,
/// with nothing to position, and shows on the event at once.
///
/// [context] says where a toast shows: the nearest `ToastHost`.
Future<void> pickEventCover(
  BuildContext context, {
  required String eventId,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final detail = await _read(container, eventDetailProvider(eventId).future);
  final groupId = detail?.event.groupId;
  if (detail == null || groupId == null) {
    if (context.mounted) {
      ToastHost.maybeOf(context)?.show(
        AppToastMessage.problem(
          AppLocalizations.of(context).eventCoverChangeFailed,
          onRetry: () {
            if (context.mounted) {
              unawaited(pickEventCover(context, eventId: eventId));
            }
          },
        ),
      );
    }
    return;
  }
  final (pass, _) = await (
    _read(container, photosPassProvider(groupId).future),
    _read(container, eventCoversProvider.future),
  ).wait;
  final state = pass?.state ?? PhotosPassState.never;
  final photos = state == PhotosPassState.never
      ? const <EventPhoto>[]
      : await _read(container, eventPhotosProvider(eventId).future) ??
            const <EventPhoto>[];
  if (!context.mounted) return;
  final picking = _Picking(
    container: container,
    detail: detail,
    photos: photos,
    photoStays: state == PhotosPassState.on,
  );
  final cover = container.read(eventCoverProvider(eventId));
  final past = detail.event.isPastAt(container.read(clockProvider).now());
  if (past && photos.isNotEmpty) {
    return picking.fromEvent(context, offersNone: true);
  }
  if (cover.onEvent) return picking.menu(context);
  return picking.fromPhone();
}

/// What a provider reads, held until it is there, or null when it can't
/// be read.
Future<T?> _read<T>(
  ProviderContainer container,
  ProviderListenable<Future<T>> provider,
) async {
  final held = container.listen(provider, (_, _) {});
  try {
    return await held.read();
  } on Exception {
    return null;
  } finally {
    held.close();
  }
}

/// One go at an event's cover, with what it needs already read.
class _Picking {
  const _Picking({
    required this.container,
    required this.detail,
    required this.photos,
    required this.photoStays,
  });

  final ProviderContainer container;
  final EventDetail detail;

  /// The event's photos that can be its cover.
  final List<EventPhoto> photos;

  /// Whether a photo is still on the event once it isn't the cover: it is
  /// with Rounds+, and without it the cover is the only picture there is.
  final bool photoStays;

  String get _eventId => detail.event.id;

  /// One photo from the phone's own library (V2CoverPhone). Backing out
  /// changes nothing.
  Future<void> fromPhone() async {
    // The app's own queue, which carries on whatever becomes of the screen.
    final queue = container.read(photoUploadsProvider.notifier);
    final photo = await pickCoverFromPhone(container.read(photoPickerProvider));
    if (photo != null) queue.addCover(_eventId, photo);
  }

  /// One of the event's own photos, over the whole screen (V2CoverPick,
  /// V2CoverFromEvent). With [offersNone] it has "No cover" too.
  Future<void> fromEvent(
    BuildContext context, {
    required bool offersNone,
  }) async {
    final removed = await showChipInForm<bool>(
      context,
      (_) => CoverPickScreen(
        detail: detail,
        photos: photos,
        offersNone: offersNone,
      ),
    );
    if ((removed ?? false) && context.mounted) _sayRemoved(context);
  }

  /// The menu of an event that has a cover (V2CoverChange). Without
  /// photos on the event it is the free group's (V2FreeCoverChange).
  Future<void> menu(BuildContext context) {
    final strings = AppLocalizations.of(context);
    void choose(BuildContext sheet, VoidCallback act) {
      Navigator.of(sheet).pop();
      act();
    }

    return showAppSheet<void>(
      context: context,
      title: strings.eventCoverTitle,
      builder: (sheet) => AppSheetActions(
        actions: [
          AppSheetAction(
            label: strings.eventCoverChoosePhone,
            icon: AppIcons.photo,
            onTap: () => choose(sheet, () => unawaited(fromPhone())),
          ),
          if (photos.isNotEmpty)
            AppSheetAction(
              label: strings.eventCoverChooseEvent,
              icon: AppIcons.collage,
              onTap: () => choose(
                sheet,
                () => unawaited(fromEvent(context, offersNone: false)),
              ),
            ),
          AppSheetAction(
            label: strings.eventCoverRemove,
            detail: photoStays ? strings.eventCoverRemoveNote : null,
            icon: AppIcons.trash,
            onTap: () => choose(sheet, () => unawaited(remove(context))),
          ),
        ],
      ),
    );
  }

  /// Takes the cover off, and says so (V2CoverRemoved). One that hasn't
  /// gone up yet is only given up.
  Future<void> remove(BuildContext context) async {
    final onServer = container.read(eventCoverProvider(_eventId)).photoId;
    if (onServer == null) {
      container.read(photoUploadsProvider.notifier).giveUpCover(_eventId);
    } else {
      try {
        await container
            .read(eventCoversProvider.notifier)
            .choose(_eventId, null);
      } on EventPhotoFailure {
        if (context.mounted) {
          ToastHost.maybeOf(context)?.show(
            AppToastMessage.problem(
              AppLocalizations.of(context).eventCoverChangeFailed,
              onRetry: () {
                if (context.mounted) unawaited(remove(context));
              },
            ),
          );
        }
        return;
      }
    }
    if (context.mounted) {
      _sayRemoved(context, stays: photoStays && onServer != null);
    }
  }

  void _sayRemoved(BuildContext context, {bool? stays}) {
    final strings = AppLocalizations.of(context);
    ToastHost.maybeOf(context)?.show(
      AppToastMessage.confirm(
        stays ?? photoStays
            ? strings.eventCoverRemovedStays
            : strings.eventCoverRemoved,
      ),
    );
  }
}

/// One photo from the phone's own library, for a cover, or null when the
/// person backed out.
Future<ReadPhoto?> pickCoverFromPhone(PhotoPicker picker) async {
  final jpeg = await picker.pick(PhotoSource.library, maxSide: photoLongSide);
  return jpeg == null ? null : () async => jpeg;
}
