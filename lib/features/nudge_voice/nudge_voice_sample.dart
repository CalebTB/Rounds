import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'changing_sentence.dart';
import 'nudge_voice.dart';

/// One sample nudge, drawn as a phone shows a push (V2NudgeVoice): the mark
/// on a `plum` tile at `avatar-md`, the event's [title] in
/// `callout-strong` with "now" at its end, and the nudge's sentence in
/// `callout`, on `surface` with `radius-lg`.
///
/// It says [sentences]' one for [voice], changing [changeAfter] after
/// [voice] does, and never changes size (`ChangingSentence`). At large
/// text "now" goes under the title and the mark over the words
/// (`TextAndEnd`). A screen reader hears the title and the sentence.
class NudgeVoiceSample extends StatelessWidget {
  const NudgeVoiceSample({
    super.key,
    required this.title,
    required this.sentences,
    required this.voice,
    required this.changeAfter,
  });

  final String title;
  final Map<NudgeVoice, String> sentences;
  final NudgeVoice voice;
  final Duration changeAfter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      label: '$title. ${sentences[voice]}',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.radiusLg),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space3,
            ),
            child: TextAndEnd(
              endLeads: true,
              endMaxShare: null,
              underGap: AppSpacing.space2,
              end: const _MarkTile(),
              text: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextAndEnd(
                    beside: AppSpacing.space2,
                    underGap: 0,
                    text: WidestWordFits(
                      child: Text(
                        title,
                        style: AppTextStyles.calloutStrong.copyWith(
                          color: c.text,
                        ),
                      ),
                    ),
                    end: Text(
                      AppLocalizations.of(context).inAppBannerNow,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ),
                  ChangingSentence(
                    sentences: sentences,
                    shown: voice,
                    changeAfter: changeAfter,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mark in `on-plum` and coral on a `plum` tile, as the app's icon
/// stands beside a push.
class _MarkTile extends StatelessWidget {
  const _MarkTile();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarMd),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.plum,
          borderRadius: BorderRadius.circular(AppRadii.radiusSm),
        ),
        child: Center(
          child: CirclesMark(
            colors: MarkColors.onPlum(c),
            size: NudgeVoiceAmounts.sampleMark,
          ),
        ),
      ),
    );
  }
}
