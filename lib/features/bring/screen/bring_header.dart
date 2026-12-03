import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The bring list's title in `title1`, and under it the line in `callout`
/// and `text-muted` (MvpBring: `space-2` `space-1` `space-1` round the
/// title, `space-4` under the line).
///
/// The line takes a new count in place (Motion 20, "the count line takes
/// the new total"): it settles up from `space-1` in `durationFast`, and
/// with Reduce Motion on it crossfades (`TickIn`).
class BringHeader extends StatelessWidget {
  const BringHeader({super.key, required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space1,
        children: [
          Semantics(
            header: true,
            child: OneWordFits(
              title,
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
          Semantics(
            liveRegion: true,
            child: TickIn(
              value: line,
              child: Text(
                line,
                style: AppTextStyles.callout.copyWith(color: c.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
