import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/santa_failure.dart';
import '../models/santa_answer.dart';
import '../models/santa_detail.dart';
import '../state/santa_answer_controller.dart';
import 'santa_people.dart';

/// "Are you in?" (MvpSanta): a section card with the heading in
/// `headline`, the line naming who draws names in `footnote`, and the
/// choice of "I'm in" and "Not this year" on a `bg` track, nothing picked
/// until you answer, the picked one with a check before its words
/// (MvpSantaIn). Separate from the RSVP and changeable until the draw.
///
/// A pick shows at once and saves behind it (Motion 5, as the RSVP); when
/// the save fails the answer goes back to what it was and a problem toast
/// says so, with Retry, which sends the same answer again.
class SantaAskCard extends ConsumerWidget {
  const SantaAskCard({super.key, required this.detail, required this.people});

  final SantaDetail detail;
  final SantaPeople people;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final host = people.nameOf(detail.hostId);
    final explainer = detail.isHost
        ? strings.santaAskExplainerYou
        : host == null
        ? strings.santaAskExplainerNoHost
        : strings.santaAskExplainer(host);
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  strings.santaAskTitle,
                  style: AppTextStyles.headline.copyWith(color: c.text),
                ),
              ),
              Text(
                explainer,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
          AppChoice<SantaAnswer>(
            semanticLabel: strings.santaAskTitle,
            inCard: true,
            ticks: true,
            picked: detail.myAnswer,
            options: [
              AppChoiceOption(
                value: SantaAnswer.joined,
                label: strings.santaAnswerIn,
              ),
              AppChoiceOption(
                value: SantaAnswer.notThisYear,
                label: strings.santaAnswerOut,
              ),
            ],
            onPicked: (answer) => _answer(
              // The app's own container, which outlives this screen, so a
              // Retry in a toast still left showing works after it has gone.
              ProviderScope.containerOf(context, listen: false),
              ToastHost.maybeOf(context),
              strings,
              answer,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _answer(
    ProviderContainer container,
    ToastController? toasts,
    AppLocalizations strings,
    SantaAnswer answer,
  ) async {
    final problem = await container
        .read(santaAnswerProvider(detail.eventId).notifier)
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
        onRetry: () => _answer(container, toasts, strings, answer),
      ),
    );
  }
}
