import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The top of the Secret Santa screen (MvpSanta): its [title], "Secret
/// Santa", in `title-1`, then [line] in `callout`, `text-muted`, such as
/// "$30 limit · swap on Sat, Dec 19". Your wish list after the draw has
/// the same top. `space-2` above the title, `space-1` under it,
/// `space-4` under the line, `space-1` in from the sides.
class SantaHeader extends StatelessWidget {
  const SantaHeader({super.key, required this.title, required this.line});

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
          Text(line, style: AppTextStyles.callout.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}
