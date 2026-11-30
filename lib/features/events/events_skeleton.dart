import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event.dart';
import 'event_card.dart';
import 'event_section_label.dart';
import 'event_start.dart';
import 'event_summary.dart';
import 'held_date_tile.dart';
import 'rsvp_response.dart';

/// The Events tab while its first load runs (Loading README, Skeleton):
/// the first heading as a block, then cards in the shape MvpHomeLoading
/// draws an event card on its way, a tile and two lines. No board draws
/// this tab loading.
///
/// It shows nothing for its first 300 ms, then pulses (`SkeletonPulse`).
/// Screen readers hear "Loading your events" once.
///
/// The heading holds the widest of the words that can land there, This
/// week and every month with its year, and each card the size of a real
/// card: the widest tile, and its chip in each of its four words, which
/// goes under the words when it would crowd them. It can't know the
/// title: one whose widest word sends the tile over the words, at the
/// largest text on a small phone, lands taller.
class EventsSkeleton extends StatelessWidget {
  const EventsSkeleton({super.key});

  /// Enough cards to fill a phone, so the list doesn't grow when it lands.
  static const _cards = 4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              child: QuietStart(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: strings.eventsLoadingLabel,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _SkeletonHeading(),
                        for (var i = 0; i < _cards; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              top: i == 0 ? 0 : AppSpacing.space2,
                            ),
                            child: AppCard(
                              child: EventCardSkeletonBody(index: i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The first heading on its way: a block over the widest words it can
/// land with.
class _SkeletonHeading extends StatelessWidget {
  const _SkeletonHeading();

  /// A year that is never this one, so every month carries it. Never shown.
  static final _laterYear = CalendarDay(9999, DateTime.january, 1);
  static final _thisYear = CalendarDay(2000, DateTime.january, 1);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return HeldPlace(
      over: Padding(
        padding: EventSectionLabel.padding,
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: SkeletonText(
            style: AppTextStyles.overline,
            widthFactor: ComponentAmounts.skeletonDetailWidths.first,
          ),
        ),
      ),
      child: Stack(
        children: [
          for (final words in [
            strings.eventsThisWeek,
            for (var month = 1; month <= DateTime.monthsPerYear; month++)
              EventSectionLabel.sectionWords(
                strings,
                CalendarDay(_laterYear.year, month, 1),
                _thisYear,
              ),
          ])
            EventSectionLabel(text: words),
        ],
      ),
    );
  }
}

/// A card's content on its way: the tile's block and a block for the
/// title's line and the details', held at the size of a real card. The
/// Events tab's, and Coming up's on Home. [index] picks the blocks'
/// widths, so cards one under another differ.
class EventCardSkeletonBody extends StatelessWidget {
  const EventCardSkeletonBody({super.key, required this.index});

  final int index;

  /// An event for the card's size, with a two-digit day, a headcount and
  /// each answer, and cancelled: never shown.
  static EventSummary _sample(
    String title,
    RsvpResponse? answer, {
    bool cancelled = false,
  }) => EventSummary(
    event: Event(
      id: '',
      groupId: '',
      creatorId: '',
      title: title,
      start: StartsOn(CalendarDay(2000, DateTime.january, 28)),
      endsAt: DateTime.utc(2000, DateTime.january, 29),
      secretSanta: false,
      createdAt: DateTime.utc(2000),
      status: cancelled ? EventStatus.cancelled : EventStatus.scheduled,
    ),
    myAnswer: answer,
    goingCount: 0,
    maybeCount: 0,
    noCount: 0,
    goingIds: const [],
  );

  @override
  Widget build(BuildContext context) {
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    final strings = AppLocalizations.of(context);
    final today = CalendarDay(2000, DateTime.january, 1);
    return HeldPlace(
      over: Row(
        spacing: AppSpacing.space3,
        children: [
          const HeldDateTile(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonText(
                  style: AppTextStyles.bodyStrong,
                  widthFactor: titles[index % titles.length],
                ),
                SkeletonText(
                  style: AppTextStyles.footnote,
                  widthFactor: details[index % details.length],
                ),
              ],
            ),
          ),
        ],
      ),
      child: Stack(
        children: [
          for (final answer in [null, ...RsvpResponse.values])
            EventCardBody(
              summary: _sample(strings.tabEvents, answer),
              today: today,
              zone: const SystemTimeZone(),
              going: _twoDigitHeadcount,
              upNext: false,
            ),
          EventCardBody(
            summary: _sample(strings.tabEvents, null, cancelled: true),
            today: today,
            zone: const SystemTimeZone(),
            going: _twoDigitHeadcount,
            upNext: false,
            cancelledLine: strings.eventCardCancelledByYou,
          ),
        ],
      ),
    );
  }

  /// A headcount of two digits, for a details line as wide as most.
  static const _twoDigitHeadcount = 99;
}
