import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../skeleton/held_place.dart';
import '../skeleton/skeleton_text.dart';

/// A section's `title-2` heading on a screen: `space-6` above, `space-2`
/// below, `space-1` in from the sides ("Members" on MvpCrew, "Get started"
/// on MvpHomeNew).
///
/// [AppSectionHeading.skeleton] is the same heading on its way, drawn as a
/// block, as MvpHomeLoading draws its headings: it holds the heading's
/// real size, wrapped where it wraps, so nothing moves when it lands.
class AppSectionHeading extends StatelessWidget {
  const AppSectionHeading(this.text, {super.key}) : _skeleton = false;

  /// [text] is the heading that will show, laid out unseen for its size.
  const AppSectionHeading.skeleton(this.text, {super.key}) : _skeleton = true;

  final String text;
  final bool _skeleton;

  @override
  Widget build(BuildContext context) {
    final words = Text(
      text,
      style: AppTextStyles.title2.copyWith(color: context.colors.text),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space6,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: _skeleton
          ? HeldPlace(
              over: Align(
                alignment: AlignmentDirectional.topStart,
                child: SkeletonText(
                  style: AppTextStyles.title2,
                  widthFactor: ComponentAmounts.skeletonDetailWidths.first,
                ),
              ),
              child: words,
            )
          : Semantics(header: true, child: words),
    );
  }
}
