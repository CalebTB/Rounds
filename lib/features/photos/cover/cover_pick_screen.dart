import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/theme/event_cover_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../../events/event_detail.dart';
import '../../events/event_words.dart';
import '../../events/rsvp_response.dart';
import '../data/event_photo.dart';
import '../data/event_photo_failure.dart';
import '../data/photo_reads.dart';
import '../shared/event_photo_tile.dart';
import '../shared/photo_grid.dart';
import 'cover_pick_mark.dart';
import 'event_cover_card.dart';
import 'event_cover_picture.dart';
import 'event_covers.dart';

/// The host picks an event's cover from its own photos (V2CoverPick,
/// V2CoverFromEvent): Cancel, "Event cover" and Done, a card with the
/// picked photo over the event's name and day, as it will look on Home,
/// then every photo, three in a row, edge to edge, the picked one ringed
/// with a tick.
///
/// A tap picks, and the card's picture crossfades to it; nothing is saved
/// until Done. With [offersNone], once the event is over, "No cover" takes
/// the picked one off, and the card folds down to its words. A save that
/// fails stays here and says so, with Retry.
///
/// The photos are heard live: one removed on another phone leaves the grid,
/// and if it was the picked one the pick goes back to the cover the event
/// had.
///
/// It pops with true when Done took the cover off.
class CoverPickScreen extends ConsumerStatefulWidget {
  const CoverPickScreen({
    super.key,
    required this.detail,
    required this.photos,
    required this.offersNone,
  });

  final EventDetail detail;

  /// The event's photos as it opens: not empty, newest first
  /// (`eventPhotosProvider`).
  final List<EventPhoto> photos;
  final bool offersNone;

  @override
  ConsumerState<CoverPickScreen> createState() => _CoverPickScreenState();
}

class _CoverPickScreenState extends ConsumerState<CoverPickScreen> {
  final _toasts = GlobalKey();
  late final String? _was = ref
      .read(eventCoverProvider(widget.detail.event.id))
      .photoId;
  late String? _picked = _was;
  bool _saving = false;

  /// The photos there are now.
  late List<EventPhoto> _photos = widget.photos;

  /// Lets go of a picked photo that isn't on the event any more.
  void _follow(List<EventPhoto> photos) {
    setState(() {
      _photos = photos;
      if (_picked != null && _pickedPhoto == null) _picked = _was;
    });
  }

  Future<void> _done() async {
    if (_saving) return;
    final navigator = Navigator.of(context);
    final picked = _picked;
    if (picked == _was) return navigator.pop();
    _saving = true;
    try {
      await ref
          .read(eventCoversProvider.notifier)
          .choose(widget.detail.event.id, picked);
      if (mounted) navigator.pop(picked == null);
    } on EventPhotoFailure {
      _saving = false;
      if (!mounted) return;
      ToastHost.maybeOf(_toasts.currentContext ?? context)?.show(
        AppToastMessage.problem(
          AppLocalizations.of(context).eventCoverChangeFailed,
          onRetry: () {
            if (mounted) unawaited(_done());
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final photos = _photos;
    final eventId = widget.detail.event.id;
    ref.listen(eventPhotosProvider(eventId), (_, read) {
      if (read.value case final now?) _follow(now);
    });
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: strings.eventCoverTitle,
          onCancel: () => Navigator.of(context).pop(),
          actionLabel: strings.eventCoverDone,
          onAction: _done,
        ),
        body: ToastHost(
          child: WhileShown(
            listen: liveEventPhotosProvider(eventId),
            child: CustomScrollView(
              key: _toasts,
              slivers: [
                SliverToBoxAdapter(
                  child: ContentMargins(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.space2),
                        _PickedCard(
                          detail: widget.detail,
                          picked: _pickedPhoto,
                        ),
                        _PickNote(
                          onNone: widget.offersNone
                              ? () => setState(() => _picked = null)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverPhotoGrid(
                    count: photos.length,
                    tile: (context, index) {
                      final photo = photos[index];
                      final picked = photo.id == _picked;
                      return MergeSemantics(
                        key: ValueKey(photo.id),
                        child: Semantics(
                          selected: picked,
                          child: EventPhotoTile(
                            photo: photo,
                            radius: 0,
                            semanticLabel: strings.eventCoverPhotoLabel(
                              index + 1,
                              photos.length,
                            ),
                            over: CoverPickMark(picked: picked),
                            onTap: (_) => setState(() => _picked = photo.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  EventPhoto? get _pickedPhoto {
    for (final photo in _photos) {
      if (photo.id == _picked) return photo;
    }
    return null;
  }
}

/// The card at the top: the picked photo over the event's name, and "Sat,
/// Oct 17 · 8 went", or "Today · 8 going" while it is still to come.
class _PickedCard extends ConsumerWidget {
  const _PickedCard({required this.detail, required this.picked});

  final EventDetail detail;
  final EventPhoto? picked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final event = detail.event;
    final photo = picked;
    ImageProvider? picture(String path) =>
        ref.watch(eventPhotoImageProvider(path)).value;
    return PictureTopCard(
      shown: photo != null,
      height: EventCoverAmounts.pickCard,
      kind: AppCardKind.section,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space3,
      ),
      picture: CoverLayers(
        layers: [
          if (photo != null) ...[
            ?picture(photo.smallPath),
            ?picture(photo.path),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          OneWordFits(
            event.title,
            style: AppTextStyles.headline.copyWith(color: c.text),
          ),
          if (_line(ref, strings) case final line?)
            Text(
              line,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
        ],
      ),
    );
  }

  String? _line(WidgetRef ref, AppLocalizations strings) {
    final event = detail.event;
    if (event.hasNoDay) return null;
    final zone = ref.watch(phoneTimeZoneProvider);
    final clock = ref.watch(clockProvider);
    final now = clock.now();
    final day = event.datedStart.dayIn(zone);
    final groupId = event.groupId;
    final crew = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value;
    // As the event page counts them: only who is still in the group.
    final going = [
      for (final id in detail.idsAnswering(RsvpResponse.going))
        if (crew == null || crew.member(id) != null) 1 + detail.guestsOf(id),
    ].fold(0, (sum, each) => sum + each);
    return eventDetailsLine(strings, [
      day == PhoneToday.of(clock, zone).day
          ? strings.eventCoverPickToday
          : strings.eventDay(day.toDateTime()),
      if (going > 0)
        event.isPastAt(now)
            ? strings.eventsPastWent(going)
            : strings.eventGoingCount(going),
    ]);
  }
}

/// "Everyone in the event sees it.", and "No cover" at its end when there
/// is that choice ([onNone]).
class _PickNote extends StatelessWidget {
  const _PickNote({required this.onNone});

  final VoidCallback? onNone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final onNone = this.onNone;
    final note = Text(
      strings.eventCoverPickNote,
      style: AppTextStyles.callout.copyWith(color: c.textMuted),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space4,
        AppSpacing.space1,
        AppSpacing.space3,
      ),
      child: onNone == null
          ? note
          : TextAndEnd(
              endMaxShare: null,
              text: note,
              // Its words, so the row is as tall as its line, with the
              // full target round them.
              end: TapSlop(
                child: Pressable(
                  onTap: onNone,
                  child: Text(
                    strings.eventCoverNone,
                    style: AppTextStyles.calloutStrong.copyWith(color: c.text),
                  ),
                ),
              ),
            ),
    );
  }
}
