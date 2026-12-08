import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import '../santa/models/santa_detail.dart';
import '../santa/state/santa_answer_controller.dart';
import 'event_answer_controller.dart';
import 'santa_question.dart';
import 'santa_question_controller.dart';

/// Your RSVP (MvpEvent): Going, Maybe and Can't go, with nothing picked
/// until you answer. A pick shows at once and saves behind it (Sprint 2;
/// Motion 5); when the save fails the answer goes back to what it was and
/// a problem toast says so, with Retry, which sends the same answer again
/// (decision 4; ErrorState README, "An action fails (RSVP, pay, send)").
///
/// On an event with [secretSanta] on, a Going tap from anything else asks
/// "Join Secret Santa too?" inside the same card, under the answers, while
/// you haven't answered it and names aren't drawn (MvpSantaEventAsk,
/// `SantaQuestion`, `santaQuestionProvider`). It opens `durationFast`
/// after Going fills and folds away at once when answered (Motions 35 to
/// 37). Maybe, Can't go, and an RSVP that didn't save close it. An event
/// without Secret Santa never reads one.
///
/// "Bringing anyone?" sits under it while you're going (`BringingAnyone`,
/// on the event page).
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
    final asking = secretSanta && ref.watch(santaQuestionProvider(eventId));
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
      below: secretSanta ? _question(asking, santa) : null,
      onPicked: (response) {
        // The app's own container, which outlives this page, so a Retry in
        // a toast still left showing works after the page has gone.
        final container = ProviderScope.containerOf(context, listen: false);
        if (secretSanta) {
          container
              .read(santaQuestionProvider(eventId).notifier)
              .picked(was: answer, now: response, santa: santa);
        }
        unawaited(
          _answer(container, ToastHost.maybeOf(context), strings, response),
        );
      },
    );
  }

  /// The question, opening `durationPress` and `durationFast` after the
  /// tap, as Going fills, and folding at once, its height on `easeGlide`
  /// (Motions 35 to 37), with the words it showed while it folds.
  Widget _question(bool asking, SantaDetail? santa) => HeldUnfold(
    open: asking && santa != null,
    openAfter: AppDurations.durationPress + AppDurations.durationFast,
    heightCurve: AppEasing.easeGlide,
    child: santa == null
        ? const SizedBox.shrink()
        : SantaQuestion(detail: santa),
  );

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
    if (secretSanta) {
      container.read(santaQuestionProvider(eventId).notifier).close();
    }
    toasts?.show(
      AppToastMessage.problem(
        strings.eventRsvpFailed,
        onRetry: () => _answer(container, toasts, strings, response),
      ),
    );
  }
}
