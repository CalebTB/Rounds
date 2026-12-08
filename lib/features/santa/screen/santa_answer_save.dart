import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/santa_failure.dart';
import '../models/santa_answer.dart';
import '../state/santa_answer_controller.dart';

/// Saves [answer] to [eventId]'s Secret Santa, as "Are you in?" on its
/// screen (`SantaAskCard`) and the question on the event page
/// (`SantaQuestion`) both do: it shows at once and saves behind. When the
/// save fails a problem toast says so, with Retry, which sends the same
/// answer again; when names were drawn meanwhile a toast says that
/// instead, with no Retry.
///
/// [container] is the app's own, which outlives the screen, so a Retry in
/// a toast still left showing works after the screen has gone.
Future<void> saveSantaAnswer({
  required ProviderContainer container,
  required ToastController? toasts,
  required AppLocalizations strings,
  required String eventId,
  required SantaAnswer answer,
}) async {
  final problem = await container
      .read(santaAnswerProvider(eventId).notifier)
      .pick(answer);
  if (problem == null) return;
  // Too late, not broken: the screen is moving on to the draw, and
  // sending it again can't help.
  if (problem == SantaProblem.alreadyDrawn) {
    toasts?.show(AppToastMessage.confirm(strings.santaAnswerJustDrawn));
    return;
  }
  toasts?.show(
    AppToastMessage.problem(
      strings.santaAnswerFailed,
      onRetry: () => saveSantaAnswer(
        container: container,
        toasts: toasts,
        strings: strings,
        eventId: eventId,
        answer: answer,
      ),
    ),
  );
}
