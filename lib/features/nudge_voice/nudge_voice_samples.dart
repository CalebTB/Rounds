import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'nudge_line.dart';
import 'nudge_voice.dart';
import 'nudge_voice_sample.dart';

/// The three sample nudges over the voices (V2NudgeVoice): an answer, a
/// share and something to bring for "Game night", from the owner
/// ([firstName]), in [voice]. On `fill` with `radius-lg`, `space-3` round
/// them and `space-2` between them.
///
/// When [voice] changes they change their words one after another,
/// `durationStagger` apart, top to bottom (Motion 69). With Reduce Motion
/// on, all three at once.
class NudgeVoiceSamples extends StatelessWidget {
  const NudgeVoiceSamples({
    super.key,
    required this.voice,
    required this.firstName,
  });

  final NudgeVoice voice;
  final String firstName;

  /// The boards' three.
  static const lines = [NudgeLine.answer, NudgeLine.pay, NudgeLine.bringOne];

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final names = (
      name: firstName,
      label: strings.nudgeVoiceSampleItem,
      // Not in these three sentences.
      when: '',
      amount: '',
      note: '',
      label2: '',
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: strings.nudgeVoiceSamplesLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusLg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space2,
            children: [
              for (final (index, line) in lines.indexed)
                NudgeVoiceSample(
                  title: strings.nudgeVoiceSampleEvent,
                  sentences: {
                    for (final voice in NudgeVoice.values)
                      voice: strings.nudgeLine(line, voice, names),
                  },
                  voice: voice,
                  changeAfter: AppDurations.durationStagger * index,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
