import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/connectivity/connectivity_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/event_photo.dart';
import '../data/photo_reads.dart';
import '../locked/photos_lapsed_line.dart';
import '../locked/photos_locked_page.dart';
import '../shared/photo_places.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_pages_layout.dart';
import 'event_photo_adding.dart';
import 'event_photo_entries.dart';
import 'event_photos_access.dart';
import 'event_photos_grid.dart';
import 'event_photos_states.dart';
import 'event_photos_status.dart';
import 'event_photos_words.dart';

/// An event's Photos page, beside its Details (V2PhotosAll): how many
/// photos from whom, with Add at the end of the line, after Collage once
/// the event is over (V2CollageStart), and under it every photo, newest
/// first, edge to edge. A tap opens one full screen.
///
/// While it shows, photos are heard live (`liveEventPhotosProvider`,
/// `WhileShown`): a friend's land the way this phone's do, with no ring
/// (Motion 54), "and never move the row being looked at": one that comes
/// while the page is scrolled away from its top waits until it is back
/// there.
///
/// This phone's own photos show from the moment they are picked, on their
/// way (`EventPhotoEntryTile`), under a card that says how they are doing
/// (`EventPhotosStatus`): adding, waiting for the phone to be back online,
/// failed, or the event full. Add leaves the line while photos are on
/// their way, and where no more can be added.
///
/// With none yet it says so and offers Add photos (V2PhotosEmpty,
/// V2PhotosLiveEmpty); while they load, their shape (V2PhotosLoading);
/// when that fails, Try again (V2PhotosError). After the group's Rounds+
/// has ended the photos stay under the line that says so
/// (`PhotosLapsedLine`, V2PhotosLapsed), and a group that never had it
/// sees the page that offers it (`PhotosLockedPage`, V2PhotosLocked).
///
/// Its scroll starts with [top], the event's heading and the room its
/// switch takes (`EventPages`).
class EventPhotosPage extends ConsumerStatefulWidget {
  const EventPhotosPage({
    super.key,
    required this.eventId,
    required this.access,
    required this.past,
    required this.top,
    required this.scroll,
    required this.personId,
    required this.nameOf,
    required this.onAdd,
  });

  final String eventId;
  final EventPhotosAccess access;

  /// Whether the event's day is over.
  final bool past;
  final EventPagesTop top;
  final ScrollController scroll;

  /// The signed-in person, whose photos are "yours".
  final String personId;

  /// A person's first name, or null for someone no longer in the group.
  final String? Function(String personId) nameOf;

  /// Opens Add photos.
  final VoidCallback onAdd;

  @override
  ConsumerState<EventPhotosPage> createState() => _EventPhotosPageState();
}

class _EventPhotosPageState extends ConsumerState<EventPhotosPage> {
  /// The photos shown so far, and the tiles: what isn't among them next
  /// time is new.
  Set<String>? _shownPhotos;
  Set<String>? _shownTiles;

  /// Friends' photos that came while the page was scrolled down.
  final _held = <String>{};

  bool get _atTop =>
      !widget.scroll.hasClients || widget.scroll.position.pixels <= 0;

  @override
  void initState() {
    super.initState();
    widget.scroll.addListener(_scrolled);
  }

  @override
  void didUpdateWidget(EventPhotosPage old) {
    super.didUpdateWidget(old);
    if (old.scroll == widget.scroll) return;
    old.scroll.removeListener(_scrolled);
    widget.scroll.addListener(_scrolled);
  }

  @override
  void dispose() {
    widget.scroll.removeListener(_scrolled);
    super.dispose();
  }

  /// Back at the top, the photos that waited land.
  void _scrolled() {
    if (_held.isNotEmpty && _atTop) setState(_held.clear);
  }

  /// The tiles to show for [photos], and which of them are new this time,
  /// each with its turn to pop in.
  ({List<EventPhotoEntry> entries, Map<String, int> fresh}) _tiles(
    List<EventPhoto> photos,
    EventPhotoAdding adding,
  ) {
    final shownPhotos = _shownPhotos;
    final atTop = _atTop;
    final here = {for (final photo in photos) photo.id};
    _held.retainAll(here);
    if (shownPhotos != null && !atTop) {
      for (final photo in photos) {
        if (!shownPhotos.contains(photo.id) &&
            !adding.landed.containsKey(photo.id)) {
          _held.add(photo.id);
        }
      }
    }
    final entries = eventPhotoEntries(
      adding: adding,
      photos: photos,
      held: _held,
    );
    final shownTiles = _shownTiles;
    final fresh = <String, int>{};
    if (shownTiles != null) {
      for (final entry in entries) {
        if (!shownTiles.contains(entry.key)) fresh[entry.key] = fresh.length;
      }
    }
    _shownPhotos = here.difference(_held);
    _shownTiles = {for (final entry in entries) entry.key};
    return (entries: entries, fresh: fresh);
  }

  String _labelOf(EventPhotoEntry entry, AppLocalizations strings) {
    final by = entry.photo?.userId;
    if (entry.fromThisPhone || by == widget.personId) {
      return strings.photosEventPhotoYours;
    }
    final name = by == null ? null : widget.nameOf(by);
    return name == null
        ? strings.photosEventPhotoSomeone
        : strings.photosEventPhoto(name);
  }

  @override
  Widget build(BuildContext context) {
    final access = widget.access;
    final Widget page;
    if (access.page == EventPhotosKind.locked) {
      page = _scroll(
        // The card sits `space-4` under the switch (V2PhotosLocked), which
        // keeps `space-3` itself.
        ContentMargins(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space1),
            child: PhotosLockedPage(groupId: access.groupId),
          ),
        ),
      );
    } else {
      page = WhileShown(
        listen: liveEventPhotosProvider(widget.eventId),
        child: PhotoPlacesScope(child: _photos(context)),
      );
    }
    return page;
  }

  /// The page's scroll: the heading and the switch's room over [under],
  /// in one piece, so what is under them is built and found even where
  /// they are taller than the screen; then [rest], then room at the
  /// bottom. With [middle], [under] sits in the middle of the room left.
  Widget _scroll(
    Widget under, {
    List<Widget> rest = const [],
    bool middle = false,
  }) {
    final top = widget.top;
    return CustomScrollView(
      controller: widget.scroll,
      slivers: [
        top.stays,
        if (middle)
          SliverLayoutBuilder(
            builder: (context, constraints) => SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  top.room,
                  top.middle(
                    page:
                        constraints.viewportMainAxisExtent - AppSpacing.space6,
                    child: under,
                  ),
                ],
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [top.room, under],
            ),
          ),
        ...rest,
        const SliverPadding(
          padding: EdgeInsets.only(bottom: AppSpacing.space6),
        ),
      ],
    );
  }

  Widget _photos(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final access = widget.access;
    final eventId = widget.eventId;
    final read = ref.watch(eventPhotosProvider(eventId));
    final adding = ref.watch(eventPhotoAddingProvider(eventId));
    final online = ref.watch(isOnlineProvider).value ?? true;
    final photos = read.value;
    if (photos == null) {
      if (read.hasError) {
        return _scroll(
          middle: true,
          EventPhotosError(
            retrying: read.isLoading,
            onRetry: () => ref.invalidate(eventPhotosProvider(eventId)),
          ),
        );
      }
      return _scroll(const EventPhotosLoading());
    }
    final (:entries, :fresh) = _tiles(photos, adding);
    final full = photos.length >= EventPagesAmounts.eventHolds;
    final canAdd = access.canAdd && !full;
    if (entries.isEmpty) {
      return _scroll(
        middle: true,
        EventPhotosEmpty(
          past: widget.past,
          onAdd: canAdd ? widget.onAdd : null,
        ),
      );
    }
    final controller = ref.read(eventPhotoAddingProvider(eventId).notifier);
    final lapsed = access.lapsed;
    final status = EventPhotosStatus.shows(
      adding: adding,
      full: access.canAdd && full,
    );
    return _scroll(
      ContentMargins(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.space1,
                bottom: AppSpacing.space3,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
                child: TextAndEnd(
                  // The buttons go under once the count wouldn't fit.
                  endMaxShare: null,
                  text: Text(
                    strings.eventPhotosCount(
                      entries: entries,
                      personId: widget.personId,
                      nameOf: widget.nameOf,
                    ),
                    style: AppTextStyles.footnote.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                  end: Wrap(
                    spacing: AppSpacing.space2,
                    runSpacing: AppSpacing.space2,
                    children: [
                      // Only once the event is over (V2CollageStart), and
                      // not after Rounds+ has ended (V2PhotosLapsed).
                      if (widget.past && access.canAdd && photos.isNotEmpty)
                        AppButton(
                          label: strings.collageTitle,
                          icon: AppIcons.collage,
                          size: AppButtonSize.small,
                          tone: AppButtonTone.secondary,
                          onPressed: () =>
                              context.push(AppRoutes.collage(eventId)),
                        ),
                      // Not while photos are on their way.
                      if (canAdd && (adding.going.isEmpty || !online))
                        AppButton(
                          label: strings.photosEventAdd,
                          icon: AppIcons.plus,
                          size: AppButtonSize.small,
                          tone: AppButtonTone.secondary,
                          onPressed: widget.onAdd,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (status)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.space4),
                child: EventPhotosStatus(
                  adding: adding,
                  online: online,
                  full: access.canAdd && full,
                  onTryAgain: controller.tryAgain,
                  onRemoveRefused: controller.removeRefused,
                ),
              ),
            if (lapsed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.space4),
                child: PhotosLapsedLine(
                  groupId: access.groupId,
                  endedAt: access.endedAt,
                ),
              ),
          ],
        ),
      ),
      rest: [
        EventPhotosGrid(
          entries: entries,
          fresh: fresh,
          online: online,
          labelOf: (entry) => _labelOf(entry, strings),
          onFailedTap: controller.tryOrRemove,
        ),
      ],
    );
  }
}
