import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../santa/models/santa_answer.dart';
import '../santa/models/santa_detail.dart';
import '../santa/screen/santa_answer_save.dart';
import '../santa/screen/santa_words.dart';

/// "Join Secret Santa?" under the RSVP's three answers, inside its card,
/// `space-3` in all round: the question in `headline`, "Open to everyone,
/// coming or not. $30 limit · 6 in" under it in `footnote` and
/// `text-muted`, then, `space-3` below, I'm in and Not this year on the
/// same ticked track as the RSVP (`AppChoice`), nothing picked until you
/// answer. Picked, I'm in is `mint` with `on-mint` words and Not this year
/// `danger` with `on-danger` (Caleb, Dec 8: green for in, red for out).
///
/// It stays while you've answered the RSVP, whatever the answer, since
/// someone who can't come can still be in the swap, and you can change it
/// here until names are drawn (Sprint 16.6, decision 8). A pick shows at
/// once and saves behind, and a save that fails says so in a toast
/// (`saveSantaAnswer`). The question wraps at the larger text sizes rather
/// than being cut off.
class SantaQuestion extends StatelessWidget {
  const SantaQuestion({super.key, required this.detail});

  /// The event's Secret Santa as the page shows it.
  final SantaDetail detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  strings.eventSantaQuestionTitle,
                  style: AppTextStyles.headline.copyWith(color: c.text),
                ),
              ),
              Text(
                strings.eventSantaQuestionWords(detail),
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
          AppChoice<SantaAnswer>(
            semanticLabel: strings.eventSantaQuestionTitle,
            inCard: true,
            ticks: true,
            picked: detail.myAnswer,
            options: [
              AppChoiceOption(
                value: SantaAnswer.joined,
                label: strings.eventSantaQuestionIn,
                pickedFill: c.mint,
                pickedInk: c.onMint,
              ),
              AppChoiceOption(
                value: SantaAnswer.notThisYear,
                label: strings.eventSantaQuestionOut,
                pickedFill: c.danger,
                pickedInk: c.onDanger,
              ),
            ],
            onPicked: (answer) => unawaited(
              saveSantaAnswer(
                // The app's own container, which outlives this page, so a
                // Retry in a toast still left showing works after it has
                // gone.
                container: ProviderScope.containerOf(context, listen: false),
                toasts: ToastHost.maybeOf(context),
                strings: strings,
                eventId: detail.eventId,
                answer: answer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
