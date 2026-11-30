import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import 'event_answer_controller.dart';

/// Your RSVP (MvpEvent): Going, Maybe and Can't go, with nothing picked
/// until you answer. A pick shows at once and saves behind it (Sprint 2;
/// Motion 5); when the save fails the answer goes back to what it was and
/// a problem toast says so, with Retry, which sends the same answer again
/// (decision 4; ErrorState README, "An action fails (RSVP, pay, send)").
///
/// "Bringing anyone?" sits under it while you're going (`BringingAnyone`,
/// on the event page).
class EventRsvp extends ConsumerWidget {
  const EventRsvp({super.key, required this.eventId, required this.answer});

  final String eventId;

  /// The answer showing now: the one just picked, or the one saved.
  final RsvpResponse? answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AppChoice<RsvpResponse>(
      semanticLabel: strings.eventRsvpLabel,
      picked: answer,
      options: [
        AppChoiceOption(
          value: RsvpResponse.going,
          label: strings.eventRsvpGoing,
        ),
        AppChoiceOption(
          value: RsvpResponse.maybe,
          label: strings.eventRsvpMaybe,
        ),
        AppChoiceOption(value: RsvpResponse.no, label: strings.eventRsvpCantGo),
      ],
      onPicked: (response) => _answer(
        // The app's own container, which outlives this page, so a Retry in
        // a toast still left showing works after the page has gone.
        ProviderScope.containerOf(context, listen: false),
        ToastHost.maybeOf(context),
        strings,
        response,
      ),
    );
  }

  Future<void> _answer(
    ProviderContainer container,
    ToastController? toasts,
    AppLocalizations strings,
    RsvpResponse response,
  ) async {
    final saved = await container
        .read(eventAnswerProvider(eventId).notifier)
        .pick(response);
    if (saved) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.eventRsvpFailed,
        onRetry: () => _answer(container, toasts, strings, response),
      ),
    );
  }
}
