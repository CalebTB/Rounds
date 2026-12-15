import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import 'poll_pick_controller.dart';
import 'poll_pick_sheet.dart';
import 'poll_view.dart';
import 'poll_words.dart';

/// The host's Pick on [day] (MvpPollHost to MvpPollPick to MvpPollSet):
/// asks first (`askToPickDay`), then sends the pick
/// (`PollPickController`). [members] are the group's active members, in
/// the order they joined, for the names of those asked to reply.
///
/// Once it lands the page turns into the event in place (Motion 22) and
/// "Date set. 6 friends are marked Going." shows, counting those who said
/// Can and the host, as the server marks them. When it doesn't:
///   * the day is over by now (RD020): the problem toast says so, and the
///     page is read again (decision 5);
///   * another day was picked, the poll cancelled, or it can't be seen:
///     the page is read again, and shows what is true;
///   * no connection, or anything else: the problem toast, whose Retry
///     sends the same pick again, without asking twice.
Future<void> askAndPickDay(
  BuildContext context, {
  required PollView view,
  required PollDayView day,
  required List<CrewMember> members,
}) async {
  // The app's own container, the words and the toasts, which outlive the
  // sheet.
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final optionId = day.option.id;
  final going = view.goingIds[optionId]?.length ?? 0;
  final asked = await askToPickDay(
    context,
    day: day.day,
    line: strings.pollPickLine(
      goingCount: going,
      leftToReply: view.leftToReply(optionId, members),
    ),
  );
  if (!asked) return;
  await _send(container, strings, toasts, view.event.id, optionId, going);
}

Future<void> _send(
  ProviderContainer container,
  AppLocalizations strings,
  ToastController? toasts,
  String eventId,
  String optionId,
  int going,
) async {
  final outcome = await container
      .read(pollPickProvider(eventId).notifier)
      .pick(optionId);
  final problem = switch (outcome) {
    PickLanded() => null,
    PickSkipped() => null,
    PickRefused(:final problem) => problem,
  };
  if (outcome is PickLanded) {
    toasts?.show(AppToastMessage.confirm(strings.pollPickDone(going)));
  }
  if (problem == null) return;
  void reload() => container.invalidate(eventDetailProvider(eventId));
  switch (problem) {
    case EventsProblem.dayPassed:
      reload();
      toasts?.show(
        AppToastMessage.problem(strings.pollPickDayPassed, onRetry: reload),
      );
    case EventsProblem.pollClosed ||
        EventsProblem.cancelled ||
        EventsProblem.notFound:
      reload();
    case EventsProblem.notAMember ||
        EventsProblem.refused ||
        EventsProblem.idTaken ||
        EventsProblem.alreadyDrawn ||
        EventsProblem.polling ||
        EventsProblem.alreadyAnEvent ||
        EventsProblem.headcountClosed ||
        EventsProblem.nobodyIn ||
        EventsProblem.unreachable:
      toasts?.show(
        AppToastMessage.problem(
          strings.pollPickFailed,
          onRetry: () =>
              _send(container, strings, toasts, eventId, optionId, going),
        ),
      );
  }
}
