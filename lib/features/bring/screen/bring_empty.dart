import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Under an empty bring list's field tile: the quiet circles and the
/// heading in `title2`, centred (MvpBringEmpty: `space-8` above, `space-6`
/// at the sides, `space-2` apart with `space-2` more over the heading). The
/// circles are the size `EmptyState` draws them. The note under it is the
/// screen's foot, centred, rather than `EmptyState`'s `callout` message,
/// as the board has it.
class BringEmpty extends StatelessWidget {
  const BringEmpty({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space6,
        AppSpacing.space8,
        AppSpacing.space6,
        0,
      ),
      child: Column(
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space2),
            child: ExcludeSemantics(
              child: CirclesMark(
                colors: MarkColors.quiet(c, c.bg),
                size: AppSizes.avatarLg,
              ),
            ),
          ),
          Semantics(
            header: true,
            child: WidestWordFits(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.title2.copyWith(color: c.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
