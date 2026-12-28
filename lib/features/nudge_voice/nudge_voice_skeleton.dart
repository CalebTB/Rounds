import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'nudge_voice.dart';
import 'nudge_voice_heading.dart';

/// The page while it reads the group's voice (Loading README, Skeleton):
/// its title, then a skeleton row for each voice, which show nothing for
/// their first 300 ms. From Group settings the voice is known already, so
/// this is rare.
class NudgeVoiceSkeleton extends StatelessWidget {
  const NudgeVoiceSkeleton({super.key, required this.groupName});

  final String? groupName;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: AppSpacing.space6),
    children: [
      ContentMargins(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NudgeVoiceHeading(groupName: groupName),
            SkeletonList(rows: NudgeVoice.values.length, avatars: false),
          ],
        ),
      ),
    ],
  );
}
