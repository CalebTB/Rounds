import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/phone_time_zone.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/theme/photo_ask_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../chat/chat_card.dart';
import '../../chat/chat_clearing.dart';
import '../../crew/crew_group.dart';
import '../../events/events_providers.dart';
import '../data/event_photo.dart';
import '../data/photo_reads.dart';
import '../data/photos_pass.dart';
import '../event/add_event_photos.dart';
import '../event/event_photo_entries.dart';
import '../event/event_photos_words.dart';
import '../shared/event_photo_tile.dart';
import '../shared/photo_grid.dart';
import 'photo_ask_frame.dart';
import 'photo_pops_in.dart';

/// A card Rounds posts in an event's chat about the event's photos, in a
/// group with Rounds+ (photos-2, Part A).
///
/// - The morning after ([ChatPhotoAskCard]) it asks: "Got photos from last
///   night?" (V2ChatPhotoAsk). Once the event has photos the same card
///   says how many from whom, with the newest four, and never posts again
///   (V2ChatPhotoCount).
/// - Three days before the chat's last day ([ChatPhotoLastCallCard]) it
///   says when the chat clears, and that the photos stay
///   (V2ChatClearsSoon).
///
/// Add photos opens the event's own Add photos sheet, so they go to the
/// event and not in the chat; See all, or a photo, opens the event's
/// Photos page.
///
/// While it shows, photos are heard live: the question fades into the
/// count, the row of photos opens and each new one pops into its spot
/// (Motion 57). A new photo changes the card and adds nothing to the
/// thread.
///
/// Once the group's Rounds+ has ended nothing can be added: the photos
/// there are still show, and a question nobody can answer isn't asked.
/// Neither is it of a guest from outside the group, who can't add or see
/// its photos.
class EventPhotoAskCard extends ConsumerStatefulWidget {
  const EventPhotoAskCard({
    super.key,
    required this.eventId,
    required this.card,
    required this.crew,
    required this.viewerId,
    required this.time,
    required this.zone,
  });

  final String eventId;
  final ChatPhotoCard card;

  /// The group, whose members' names the count says.
  final CrewGroup crew;
  final String? viewerId;

  /// When it was posted, as the thread words a time.
  final String time;
  final PhoneTimeZone zone;

  @override
  ConsumerState<EventPhotoAskCard> createState() => _EventPhotoAskCardState();
}

class _EventPhotoAskCardState extends ConsumerState<EventPhotoAskCard> {
  /// The photos the card has shown, with the turn each new one pops in at,
  /// or null for one that was there when the photos were first read. Null
  /// until they are.
  Map<String, int?>? _turns;

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(eventPhotosProvider(widget.eventId)).value;
    if (photos != null) _meet(photos);
    final event = ref.watch(eventDetailProvider(widget.eventId)).value?.event;
    final pass = ref.watch(photosPassProvider(widget.crew.id)).value;
    // A guest reads the chat with a group of their own selected.
    final inGroup = event == null || event.groupId == widget.crew.id;
    // The card is only posted with Rounds+, so until the pass is read it
    // is taken to be on. The server checks each photo anyway.
    final canAdd =
        inGroup &&
        !(event?.isCancelled ?? false) &&
        (pass == null || pass.state == PhotosPassState.on);
    return WhileShown(
      listen: liveEventPhotosProvider(widget.eventId),
      child: switch (widget.card) {
        ChatPhotoAskCard(:final night) => _ask(
          context,
          photos ?? const [],
          night: night,
          canAdd: canAdd,
          eventTitle: event?.title,
        ),
        ChatPhotoLastCallCard(:final clearsAt) => _lastCall(
          context,
          count: photos?.length ?? 0,
          clearsAt: clearsAt,
          canAdd: canAdd,
          eventTitle: event?.title,
        ),
      },
    );
  }

  /// Notes the photos that are new since the last time, in the order they
  /// show.
  void _meet(List<EventPhoto> photos) {
    final met = _turns;
    if (met == null) {
      _turns = {for (final photo in photos) photo.id: null};
      return;
    }
    var turn = 0;
    for (final photo in photos) {
      if (!met.containsKey(photo.id)) met[photo.id] = turn++;
    }
  }

  Widget _ask(
    BuildContext context,
    List<EventPhoto> photos, {
    required bool night,
    required bool canAdd,
    required String? eventTitle,
  }) {
    final words = AppLocalizations.of(context);
    final some = photos.isNotEmpty;
    if (!some && !canAdd) return const SizedBox.shrink();
    return PhotoAskFrame(
      icon: AppIcons.camera,
      time: widget.time,
      title: switch ((some, night)) {
        (false, true) => words.photosAskTitle,
        (false, false) => words.photosAskTitleDay,
        (true, true) => words.photosAskCountTitle,
        (true, false) => words.photosAskCountTitleDay,
      },
      buttons: _buttons(
        context,
        canAdd: canAdd,
        some: some,
        eventTitle: eventTitle,
      ),
      children: [
        Unfold(open: !some, child: PhotoAskLine(words.photosAskBody)),
        Unfold(
          open: some,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhotoAskLine(
                words.eventPhotosCount(
                  entries: [
                    for (final photo in photos)
                      EventPhotoEntry(key: photo.id, photo: photo),
                  ],
                  personId: widget.viewerId ?? '',
                  nameOf: (id) => widget.crew.member(id)?.firstName,
                ),
              ),
              const SizedBox(height: AppSpacing.space3),
              // See all says the same to a screen reader.
              ExcludeSemantics(
                child: PhotoGrid(
                  columns: PhotoAmounts.chatCardColumns,
                  tiles: [
                    for (final photo in photos.take(
                      PhotoAskAmounts.photosShown,
                    ))
                      PhotoPopsIn(
                        key: ValueKey(photo.id),
                        turn: _turns?[photo.id],
                        child: EventPhotoTile(
                          photo: photo,
                          onTap: (_) => _seeAll(context),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _lastCall(
    BuildContext context, {
    required int count,
    required DateTime clearsAt,
    required bool canAdd,
    required String? eventTitle,
  }) {
    final words = AppLocalizations.of(context);
    final lastDay = ChatClearing.lastDayOf(clearsAt, zone: widget.zone);
    final some = count > 0;
    final line = switch ((some, canAdd)) {
      (true, true) => words.photosAskClearsStayAdd(count),
      (true, false) => words.photosAskClearsStay(count),
      (false, true) => words.photosAskClearsAdd,
      (false, false) => null,
    };
    return PhotoAskFrame(
      icon: AppIcons.clock,
      time: widget.time,
      title: words.photosAskClearsTitle(lastDay.toDateTime()),
      buttons: _buttons(
        context,
        canAdd: canAdd,
        some: some,
        eventTitle: eventTitle,
      ),
      children: [if (line != null) PhotoAskLine(line)],
    );
  }

  List<AppButton> _buttons(
    BuildContext context, {
    required bool canAdd,
    required bool some,
    required String? eventTitle,
  }) {
    final words = AppLocalizations.of(context);
    return [
      if (canAdd)
        AppButton(
          label: words.photosEventAddPhotos,
          icon: AppIcons.plus,
          size: AppButtonSize.medium,
          onPressed: eventTitle == null
              ? null
              : () => unawaited(
                  showAddEventPhotos(
                    context,
                    ref,
                    eventId: widget.eventId,
                    eventTitle: eventTitle,
                  ),
                ),
        ),
      if (some)
        AppButton(
          label: words.photosAskSeeAll,
          size: AppButtonSize.medium,
          tone: AppButtonTone.secondary,
          onPressed: () => _seeAll(context),
        ),
    ];
  }

  /// The event's Photos page, in the tab the chat was opened from, as a
  /// plan's card opens its page (`LiveCard`): the chat covers the tabs, so
  /// it gives way to the page.
  void _seeAll(BuildContext context) {
    final path = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.uri.path;
    final tab = path.startsWith(AppRoutes.events)
        ? AppRoutes.events
        : AppRoutes.home;
    context.go(AppRoutes.eventPhotosOn(tab, widget.eventId));
  }
}
