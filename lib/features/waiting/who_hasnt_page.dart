import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_waiting.dart';
import 'nudge_all_bar.dart';
import 'waiting_ask.dart';
import 'waiting_tile.dart';
import 'waiting_words.dart';

/// Who hasn't's content (V2NudgeWho, V2NudgeSent; nudges-1): "Still
/// waiting on" in `title-1`, "4 people. One push each, even for someone on
/// two lists." under it in `footnote` and `text-muted`, then each list
/// that has anyone on it, in order, No answer yet, Haven't paid and
/// Bringing nothing yet, headed in `overline` with its count, `space-4`
/// under the line and `space-5` apart, as tiles two per row
/// (`WaitingTile`). Someone on two lists has a tile on each.
///
/// [autoRow], Part C's Automatic nudges row, sits `space-5` under the
/// lists. Nudge all is pinned under the scroll (`NudgeAllBar`) while
/// anyone is waiting or it was pressed today.
///
/// Once [ticked], as a Nudge all lands, a tick pops on every tile, one
/// `durationStagger` apart from the top, the first `durationPress` after
/// the tap (Motion 32).
class WhoHasntPage extends StatelessWidget {
  const WhoHasntPage({
    super.key,
    required this.waiting,
    required this.today,
    required this.zone,
    required this.nudgedToday,
    required this.nudgedCount,
    required this.sending,
    required this.ticked,
    required this.onNudgeAll,
    this.autoRow,
  });

  final EventWaiting waiting;
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// Whether Nudge all was pressed in the last 24 hours.
  final bool nudgedToday;

  /// How many got a push from it.
  final int nudgedCount;

  final bool sending;

  /// Whether the ticks show: a Nudge all landed while the screen showed.
  final bool ticked;

  /// Null while Nudge all can't be pressed, as offline.
  final VoidCallback? onNudgeAll;

  /// The Automatic nudges row (nudges-1 Part C), or null.
  final Widget? autoRow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final lists = [
      for (final ask in WaitingAsk.values)
        if (waiting.listOf(ask).isNotEmpty) ask,
    ];
    var order = 0;
    Widget tile(WaitingAsk ask, int index) {
      final person = waiting.listOf(ask)[index];
      final place = order++;
      return WaitingTile(
        key: ValueKey('${ask.wire}:${person.id}'),
        person: person,
        line: strings.waitingLine(ask, person, today: today, zone: zone),
        ticked: ticked,
        tickAfter:
            AppDurations.durationPress + AppDurations.durationStagger * place,
      );
    }

    final count = waiting.peopleCount;
    final row = autoRow;
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      // The title has its own room under the top bar.
      contentTop: 0,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space2,
              AppSpacing.space1,
              AppSpacing.space1,
            ),
            child: Semantics(
              header: true,
              child: OneWordFits(
                strings.waitingTitle,
                style: AppTextStyles.title1.copyWith(color: c.text),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Text(
              count == 0 ? strings.waitingNobody : strings.waitingCount(count),
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
          for (final (i, ask) in lists.indexed) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.space1,
                i == 0 ? AppSpacing.space4 : AppSpacing.space5,
                AppSpacing.space1,
                AppSpacing.space2,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  strings
                      .waitingSection(ask, waiting.listOf(ask).length)
                      .toUpperCase(),
                  style: AppTextStyles.overline.copyWith(color: c.textMuted),
                ),
              ),
            ),
            AppTileGrid(
              semanticLabel: strings.waitingSection(
                ask,
                waiting.listOf(ask).length,
              ),
              tiles: [
                for (var j = 0; j < waiting.listOf(ask).length; j++)
                  tile(ask, j),
              ],
            ),
          ],
          if (row != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space5),
              child: row,
            ),
        ],
      ),
      action: count == 0 && !nudgedToday
          ? const SizedBox.shrink()
          : NudgeAllBar(
              count: count,
              done: nudgedToday,
              doneCount: nudgedCount,
              sending: sending,
              onPressed: nudgedToday ? null : onNudgeAll,
            ),
    );
  }
}
