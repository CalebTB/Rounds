import 'package:material_ui/material_ui.dart';

import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_navigation.dart';
import '../photos/event/event_pages_layout.dart';
import 'event_view.dart';
import 'live_event_costs.dart';
import 'past_event_chat.dart';
import 'past_event_costs.dart';
import 'past_event_stats.dart';
import 'who_came_card.dart';

/// A past event's page (MvpEventPast), what the event page shows once the
/// event's day is over: the Past chip, the title in `title-1`, its day and
/// place in `callout` and `text-muted`, the went stat, Who came, and Do it
/// again, which opens Create event filled in from it (Sprint 5, decision
/// 11). No RSVP: it can't be answered any more.
///
/// Under the stats, the chat: the board's note that it was cleared, or
/// until then the Chat card alone (`PastEventChat`, Sprint 9).
///
/// "A past event keeps its costs" (Sprint 10): the stats add what was
/// spent and whether it is settled (`PastEventStats`), and each cost has
/// its card under Who came (`PastEventCosts`), opening its Expense screen.
/// While the page shows, its costs are heard live
/// (`liveEventCostsProvider`, `WhileShown`): a share paid on another phone
/// shows with no pull down.
///
/// With [opening] the parts rise in after [riseAfter], as the event page's
/// do when a card grows into it (Motion 14, `RiseIn`).
///
/// A finished one-off's host gets Make it a round in place of Do it again
/// (V2OneOffOver, Sprint 17): [onMakeRound] opens its sheet. Its guests
/// get neither ([doItAgain] false): the event isn't theirs to repeat.
class PastEventPage extends StatelessWidget {
  const PastEventPage({
    super.key,
    required this.view,
    required this.line,
    this.opening = false,
    this.riseAfter = Duration.zero,
    this.onMakeRound,
    this.doItAgain = true,
    this.top,
  });

  final EventView view;

  /// The day and place line (`PastEventWords.pastEventLine`).
  final String line;
  final bool opening;
  final Duration riseAfter;

  /// Opens Make it a round, for a finished one-off's host; null for
  /// everyone else, who get Do it again.
  final VoidCallback? onMakeRound;

  /// Whether Do it again shows when there's no [onMakeRound]: false for a
  /// one-off's guests.
  final bool doItAgain;

  /// When the event has two pages (photos-1, `EventPages`), what the
  /// scroll starts with: their shared heading and the switch's room, in
  /// place of the page's own heading. Null for an event with Details
  /// alone.
  final EventPagesTop? top;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    Widget rising(int order, Widget child) =>
        RiseIn(order: order, after: riseAfter, play: opening, child: child);
    final eventId = view.event.id;
    final top = this.top;
    final content = ContentMargins(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (top == null)
            PastEventHeading(
              view: view,
              line: line,
              opening: opening,
              riseAfter: riseAfter,
            ),
          rising(
            3,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PastEventStats(eventId: eventId, wentCount: view.goingCount),
                // Its own space-3 above, so nothing stands there
                // while the chat's settings load.
                PastEventChat(event: view.event),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: WhoCameCard(view: view),
                ),
                PastEventCosts(eventId: eventId),
                if (onMakeRound != null || doItAgain)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space4),
                    child: onMakeRound != null
                        ? AppButton(
                            label: strings.pastEventMakeRound,
                            icon: AppIcons.repeat,
                            tone: AppButtonTone.secondary,
                            onPressed: onMakeRound,
                          )
                        : AppButton(
                            label: strings.pastEventDoItAgain,
                            icon: AppIcons.repeat,
                            tone: AppButtonTone.secondary,
                            onPressed: () =>
                                openEventAgain(context, view.event),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    const under = EdgeInsets.only(bottom: AppSpacing.space6);
    final page = top == null
        ? ListView(padding: under, children: [content])
        // One box under the sliver that says what stays over the scroll,
        // so the page is all built even where the heading is taller than
        // the screen.
        : CustomScrollView(
            slivers: [
              top.stays,
              SliverPadding(
                padding: under,
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [top.room, content],
                  ),
                ),
              ),
            ],
          );
    return WhileShown(listen: liveEventCostsProvider(eventId), child: page);
  }
}

/// The top of a past event's page (MvpEventPast, V2EventDetails): the
/// title in `title-1` with the Past chip after it on its line (Caleb,
/// Dec 25, 2026), and its day and place in `callout` and `text-muted`. The title, then the line, rise in when the page opens
/// from a card (Motion 14).
///
/// An event with two pages shows it once, above the switch, for both
/// (photos-1, `EventPages`; V2EventDetails).
class PastEventHeading extends StatelessWidget {
  const PastEventHeading({
    super.key,
    required this.view,
    required this.line,
    this.opening = false,
    this.riseAfter = Duration.zero,
  });

  final EventView view;

  /// The day and place line (`PastEventWords.pastEventLine`).
  final String line;
  final bool opening;
  final Duration riseAfter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    Widget rising(int order, Widget child) =>
        RiseIn(order: order, after: riseAfter, play: opening, child: child);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        rising(
          1,
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space2,
              AppSpacing.space1,
              AppSpacing.space1,
            ),
            // The chip sits on the title's line, after it, in the middle
            // of its first line; a long title wraps beside it.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.space3,
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: OneWordFits(
                      view.event.title,
                      style: AppTextStyles.title1.copyWith(color: c.text),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        MediaQuery.textScalerOf(
                          context,
                        ).scale(AppTextStyles.title1.fontSize!) *
                        AppTextStyles.title1.height!,
                  ),
                  child: Align(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: AppChip(label: strings.pastEventChip, compact: true),
                  ),
                ),
              ],
            ),
          ),
        ),
        rising(
          2,
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              0,
              AppSpacing.space1,
              AppSpacing.space3,
            ),
            child: Text(
              line,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}
