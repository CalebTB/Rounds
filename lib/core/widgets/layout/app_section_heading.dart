import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/pressable.dart';
import '../skeleton/held_place.dart';
import '../skeleton/skeleton_text.dart';
import 'text_and_end.dart';

/// A section's `title-2` heading on a screen: `space-6` above, `space-2`
/// below, `space-1` in from the sides ("Members" on MvpCrew, "Get started"
/// on MvpHomeNew).
///
/// With [linkLabel] a quiet link sits at its end in `callout` and
/// `text-muted`, as Coming up's See all (MvpHome), on a `tap-min` target;
/// it goes under the heading once the heading's widest word wouldn't fit
/// beside it (`TextAndEnd`), as a section card's link does.
///
/// [AppSectionHeading.skeleton] is the same heading on its way, drawn as a
/// block, as MvpHomeLoading draws its headings: it holds the heading's
/// real size, wrapped where it wraps, so nothing moves when it lands.
class AppSectionHeading extends StatelessWidget {
  const AppSectionHeading(this.text, {super.key, this.linkLabel, this.onLink})
    : assert((linkLabel == null) == (onLink == null)),
      _skeleton = false;

  /// [text] is the heading that will show, laid out unseen for its size,
  /// with its [linkLabel] when it will have one.
  const AppSectionHeading.skeleton(this.text, {super.key, this.linkLabel})
    : _skeleton = true,
      onLink = null;

  final String text;
  final bool _skeleton;

  /// The quiet link ("See all"), and what it opens.
  final String? linkLabel;
  final VoidCallback? onLink;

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
              child: _withLink(context, words),
            )
          : _withLink(context, Semantics(header: true, child: words)),
    );
  }

  Widget _withLink(BuildContext context, Widget heading) {
    final link = linkLabel;
    if (link == null) return heading;
    return TextAndEnd(
      endMaxShare: null,
      underGap: 0,
      text: heading,
      end: Pressable(
        onTap: onLink,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSizes.tapMin,
            minHeight: AppSizes.tapMin,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              link,
              style: AppTextStyles.callout.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
