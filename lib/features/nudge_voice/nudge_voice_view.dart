import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'nudge_voice.dart';
import 'nudge_voice_choice_row.dart';
import 'nudge_voice_heading.dart';
import 'nudge_voice_samples.dart';

/// Nudge voice once the group's voice is known (V2NudgeVoice,
/// V2NudgeVoicePlayful, V2NudgeVoiceDry): the title and its line, the three
/// sample nudges in [voice], the three voices in one group `space-4` under
/// them, and `space-3` under those who it counts for.
class NudgeVoiceView extends StatelessWidget {
  const NudgeVoiceView({
    super.key,
    required this.groupName,
    required this.firstName,
    required this.voice,
    required this.onPick,
  });

  final String groupName;

  /// The owner's own first name, whom the samples are from.
  final String firstName;
  final NudgeVoice voice;
  final ValueChanged<NudgeVoice> onPick;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NudgeVoiceHeading(groupName: groupName),
              NudgeVoiceSamples(voice: voice, firstName: firstName),
              const SizedBox(height: AppSpacing.space4),
              AppListGroup(
                children: [
                  for (final choice in NudgeVoice.values)
                    NudgeVoiceChoiceRow(
                      voice: choice,
                      on: choice == voice,
                      onTap: () => onPick(choice),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space3,
                  AppSpacing.space1,
                  0,
                ),
                child: WidestWordFits(
                  child: Text(
                    strings.nudgeVoiceFoot(groupName),
                    style: AppTextStyles.footnote.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
