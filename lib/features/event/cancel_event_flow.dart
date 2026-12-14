import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import 'cancel_event_sheet.dart';
import 'event_cancel_controller.dart';

/// Cancel event, from the host's More menu or Edit event's Cancel event
/// row (Sprint 5, decision 9): asks first (`askToCancelEvent`), then
/// cancels [event] (`EventCancelController`).
///
/// Once it is cancelled, [onCancelled] runs (Edit closes itself), and
/// "Friendsgiving cancelled" shows in the toasts [doneToasts] gives then
/// (MvpEventCancelled), the event page's. When it isn't, a problem toast
/// in [problemToasts] says why, with Retry: one that didn't get through
/// sends it again, without asking twice; one the server refused, after the
/// draw (RD009, decision 3) or from someone who isn't the host, reads the
/// event again, so the page shows what is true.
Future<void> askAndCancelEvent(
  BuildContext context, {
  required Event event,
  required ToastController? problemToasts,
  required ToastController? Function() doneToasts,
  VoidCallback? onCancelled,
}) async {
  // The app's own container and the words, which outlive the sheet and,
  // from Edit, the form.
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  if (!await askToCancelEvent(context, title: event.title)) return;
  await _send(
    container,
    strings,
    event,
    problemToasts: problemToasts,
    doneToasts: doneToasts,
    onCancelled: onCancelled,
  );
}

Future<void> _send(
  ProviderContainer container,
  AppLocalizations strings,
  Event event, {
  required ToastController? problemToasts,
  required ToastController? Function() doneToasts,
  required VoidCallback? onCancelled,
}) async {
  final outcome = await container
      .read(eventCancelProvider(event.id).notifier)
      .cancel();
  switch (outcome) {
    case EventCancelled():
      onCancelled?.call();
      doneToasts()?.show(
        AppToastMessage.confirm(strings.eventCancelDone(event.title)),
      );
    case EventNotCancelled(:final problem):
      void reload() => container.invalidate(eventDetailProvider(event.id));
      problemToasts?.show(switch (problem) {
        EventsProblem.alreadyDrawn => AppToastMessage.problem(
          strings.eventCancelDrawn,
          onRetry: reload,
        ),
        EventsProblem.notFound => AppToastMessage.problem(
          strings.eventCancelOnlyHost,
          onRetry: reload,
        ),
        // The server takes a second cancel as done; reading the event
        // again shows it cancelled.
        EventsProblem.cancelled => AppToastMessage.problem(
          strings.eventCancelFailed,
          onRetry: reload,
        ),
        // Cancel takes a poll as it takes any event (Sprint 7): none of
        // the poll problems can come back from it.
        EventsProblem.notAMember ||
        EventsProblem.refused ||
        EventsProblem.polling ||
        EventsProblem.pollClosed ||
        EventsProblem.dayPassed ||
        EventsProblem.idTaken ||
        EventsProblem.alreadyAnEvent ||
        EventsProblem.headcountClosed ||
        EventsProblem.nobodyIn ||
        EventsProblem.unreachable => AppToastMessage.problem(
          strings.eventCancelFailed,
          onRetry: () => _send(
            container,
            strings,
            event,
            problemToasts: problemToasts,
            doneToasts: doneToasts,
            onCancelled: onCancelled,
          ),
        ),
      });
    case CancelSkipped():
      break;
  }
}
