import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import '../santa/state/santa_answer_controller.dart';
import 'event_answer_controller.dart';
import 'santa_question.dart';

/// Your RSVP (MvpEvent): Going, Maybe and Can't go, with nothing picked
/// until you answer. A pick shows at once and saves behind it (Sprint 2;
/// Motion 5); when the save fails the answer goes back to what it was and
/// a problem toast says so, with Retry, which sends the same answer again
/// (decision 4; ErrorState README, "An action fails (RSVP, pay, send)").
///
/// On an event with [secretSanta] on, once you've answered, whatever the
/// answer, "Join Secret Santa?" shows inside the same card, under the
/// answers, until names are drawn (`SantaQuestion`; Sprint 16.6, decision
/// 8): someone who can't come can still be in the swap. It unfolds under
/// your first answer as Motion 5 opens "Bringing anyone?", and stays. An
/// event without Secret Santa never reads one.
///
/// "Bringing anyone?" sits under the card while you're going
/// (`BringingAnyone`, on the event page).
class EventRsvp extends ConsumerWidget {
  const EventRsvp({
    super.key,
    required this.eventId,
    required this.answer,
    required this.secretSanta,
  });

  final String eventId;

  /// The answer showing now: the one just picked, or the one saved.
  final RsvpResponse? answer;

  /// Whether the event has Secret Santa on.
  final bool secretSanta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final santa = secretSanta
        ? ref.watch(shownSantaProvider(eventId)).value
        : null;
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
      below: santa == null
          ? null
          : HeldUnfold(
              open: answer != null && !santa.isDrawn,
              child: SantaQuestion(detail: santa),
            ),
      onPicked: (response) {
        // The app's own container, which outlives this page, so a Retry in
        // a toast still left showing works after the page has gone.
        final container = ProviderScope.containerOf(context, listen: false);
        unawaited(
          _answer(container, ToastHost.maybeOf(context), strings, response),
        );
      },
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
