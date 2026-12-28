import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../app_icon/app_icon_mark.dart';
import 'nudge_voice.dart';

/// One voice to pick (V2NudgeVoice): its name in `body-strong` over its
/// line in `footnote`, and the picker's mark at its end, whose check pops
/// in when it is picked (Motion 69, as Motion 63's). At least `row-min`
/// tall, the whole row the target. The hairline over it stops `space-4`
/// short of both edges.
///
/// A screen reader hears its name, then "on now" for the one that is, and
/// its line.
class NudgeVoiceChoiceRow extends StatelessWidget {
  const NudgeVoiceChoiceRow({
    super.key,
    required this.voice,
    required this.on,
    required this.onTap,
  });

  final NudgeVoice voice;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final name = voice.label(strings);
    final detail = voice.detail(strings);
    return Pressable(
      onTap: onTap,
      semanticLabel: on
          ? strings.nudgeVoiceSpokenOn(name, detail)
          : strings.nudgeVoiceSpoken(name, detail),
      selected: on,
      child: ExcludeSemantics(
        child: RowHairline(
          hasLeading: false,
          endInset: AppSpacing.space4,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space4,
                vertical: AppSpacing.space2,
              ),
              child: Row(
                spacing: AppSpacing.space3,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WidestWordFits(
                          child: Text(
                            name,
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: c.text,
                            ),
                          ),
                        ),
                        WidestWordFits(
                          child: Text(
                            detail,
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppIconMark(on ? AppIconMarkKind.on : AppIconMarkKind.off),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
