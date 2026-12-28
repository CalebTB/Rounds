import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The page's title, "Nudge voice" in `title-1`, over its line in `callout`
/// and `text-muted` (V2NudgeVoice), inset `space-1`, with `space-4` under
/// them. The line names the group ([groupName]); without it, while the
/// group is still being read, only the title shows.
class NudgeVoiceHeading extends StatelessWidget {
  const NudgeVoiceHeading({super.key, required this.groupName});

  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final group = groupName;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          Semantics(
            header: true,
            child: WidestWordFits(
              child: Text(
                strings.nudgeVoiceTitle,
                style: AppTextStyles.title1.copyWith(color: c.text),
              ),
            ),
          ),
          if (group != null)
            WidestWordFits(
              child: Text(
                strings.nudgeVoiceIntro(AppConfig.appName, group),
                style: AppTextStyles.callout.copyWith(color: c.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}
