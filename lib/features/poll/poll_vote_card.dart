import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import 'poll_day_row.dart';
import 'poll_view.dart';
import 'poll_vote_controller.dart';
import 'poll_words.dart';

/// Which days work for you (MvpPoll): one row per day offered, earliest
/// first, each with its count and Can and Can't (`AppChoice`, small), with
/// nothing picked until you answer. Each tap shows at once and saves
/// behind (`PollVoteController`), moving as Motion 5 draws it. A day
/// already over reads in the past tile's tone; it can still be answered
/// until the host picks.
///
/// A vote that doesn't save goes back, and:
///   * no connection, or anything the page can't explain: the problem
///     toast, whose Retry sends the same vote again;
///   * the day was picked, the poll cancelled, or it can't be seen any
///     more: the page is read again, and shows what is true (Sprint 7,
///     "`pollClosed` → reload").
class PollVoteCard extends ConsumerWidget {
  const PollVoteCard({super.key, required this.view, required this.today});

  final PollView view;
  final CalendarDay today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AppListGroup(
      children: [
        for (final day in view.days)
          PollDayRow(
            key: ValueKey(day.option.id),
            day: day.day,
            today: today,
            tone: day.stillToCome ? DateTileState.answered : DateTileState.past,
            count: strings.pollCountLine(day, view.memberCount, most: false),
            end: AppChoice<bool>(
              small: true,
              semanticLabel: strings.pollDayName(day.day),
              picked: day.myVote,
              options: [
                AppChoiceOption(value: true, label: strings.pollCan),
                AppChoiceOption(value: false, label: strings.pollCant),
              ],
              onPicked: (available) => _vote(
                // The app's own container, which outlives this page, so a
                // Retry in a toast still left showing works after it went.
                ProviderScope.containerOf(context, listen: false),
                ToastHost.maybeOf(context),
                strings,
                day.option.id,
                available,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _vote(
    ProviderContainer container,
    ToastController? toasts,
    AppLocalizations strings,
    String optionId,
    bool available,
  ) async {
    final eventId = view.event.id;
    final problem = await container
        .read(pollVotesProvider(eventId).notifier)
        .vote(optionId, available: available);
    switch (problem) {
      case null:
        return;
      case EventsProblem.pollClosed ||
          EventsProblem.cancelled ||
          EventsProblem.notFound:
        container.invalidate(eventDetailProvider(eventId));
      case EventsProblem.notAMember ||
          EventsProblem.refused ||
          EventsProblem.idTaken ||
          EventsProblem.alreadyDrawn ||
          EventsProblem.polling ||
          EventsProblem.dayPassed ||
          EventsProblem.alreadyAnEvent ||
          EventsProblem.headcountClosed ||
          EventsProblem.nobodyIn ||
          EventsProblem.unreachable:
        toasts?.show(
          AppToastMessage.problem(
            strings.pollVoteFailed,
            onRetry: () =>
                _vote(container, toasts, strings, optionId, available),
          ),
        );
    }
  }
}
