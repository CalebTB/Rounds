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
import 'santa_question_controller.dart';

/// "Join Secret Santa too?" (MvpSantaEventAsk), under the RSVP's three
/// answers inside its card, `space-3` in all round: the question in
/// `headline`, "Going doesn't add you. $30 limit · 6 in" under it in
/// `footnote` and `text-muted`, then, `space-3` below, I'm in in coral and
/// Not this year in `fill`, small pill buttons in two equal columns
/// `space-2` apart.
///
/// The board keeps the question to one line, cut with "…"; here it is one
/// line at the usual text sizes on the smallest phone and wraps at the
/// larger ones instead, as `SantaEventCard`'s line does, so it is never
/// cut off.
///
/// Its words rise and fade in as it opens (Motion 35 · Santa ask); in
/// place at once with Reduce Motion on. Either answer folds it away at
/// once and saves behind (Motions 36 and 37), and a save that fails says
/// so in a toast (`saveSantaAnswer`).
class SantaQuestion extends StatelessWidget {
  const SantaQuestion({super.key, required this.detail});

  /// The event's Secret Santa as the page shows it.
  final SantaDetail detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    void answer(SantaAnswer answer) {
      // The app's own container, which outlives this page, so a Retry in a
      // toast still left showing works after the page has gone.
      final container = ProviderScope.containerOf(context, listen: false);
      container.read(santaQuestionProvider(detail.eventId).notifier).close();
      unawaited(
        saveSantaAnswer(
          container: container,
          toasts: ToastHost.maybeOf(context),
          strings: strings,
          eventId: detail.eventId,
          answer: answer,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.space3),
      child: RiseIn(
        length: AppDurations.durationBase,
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
            _Answers(
              joinLabel: strings.eventSantaQuestionIn,
              skipLabel: strings.eventSantaQuestionOut,
              onAnswer: answer,
            ),
          ],
        ),
      ),
    );
  }
}

/// I'm in and Not this year: two equal columns `space-2` apart, as the
/// board draws them, while each label fits on one line in its column.
/// Once one wouldn't, at the larger text sizes, they go one over the
/// other, each the full width, I'm in first, the way iPhone stacks a pair
/// of buttons at the accessibility sizes. A pill never wraps into a ball.
class _Answers extends StatelessWidget {
  const _Answers({
    required this.joinLabel,
    required this.skipLabel,
    required this.onAnswer,
  });

  final String joinLabel;
  final String skipLabel;
  final void Function(SantaAnswer) onAnswer;

  @override
  Widget build(BuildContext context) {
    final join = AppButton(
      label: joinLabel,
      size: AppButtonSize.small,
      fillsWidth: true,
      tone: AppButtonTone.accent,
      onPressed: () => onAnswer(SantaAnswer.joined),
    );
    final skip = AppButton(
      label: skipLabel,
      size: AppButtonSize.small,
      fillsWidth: true,
      tone: AppButtonTone.secondary,
      onPressed: () => onAnswer(SantaAnswer.notThisYear),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // A column's room for its label: half the row less the gap, less
        // the small button's `space-4` each side.
        final column = (constraints.maxWidth - AppSpacing.space2) / 2;
        final room = column - AppSpacing.space4 * 2;
        final side =
            _fitsOnOneLine(context, joinLabel, room) &&
            _fitsOnOneLine(context, skipLabel, room);
        if (!side) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [join, skip],
          );
        }
        return Row(
          spacing: AppSpacing.space2,
          children: [
            Expanded(child: join),
            Expanded(child: skip),
          ],
        );
      },
    );
  }

  /// Whether [label], in the small button's words at the phone's text
  /// size, fits on one line in [room].
  static bool _fitsOnOneLine(BuildContext context, String label, double room) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: AppTextStyles.label),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final fits = painter.width <= room;
    painter.dispose();
    return fits;
  }
}
