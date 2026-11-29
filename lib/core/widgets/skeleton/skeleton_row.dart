import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../list_row/row_hairline.dart';
import 'held_place.dart';
import 'skeleton_block.dart';
import 'skeleton_text.dart';

/// A list row that is on its way, laid out like `AppListRow` (Loading
/// preview): an `avatar-sm` circle, a title line in `body-strong` and a
/// second line in `footnote`, at least `row-min` tall, with the group's
/// hairline above it.
///
/// [index] picks the block widths, so a list of them doesn't look ruled.
///
/// Give it [holds], a real row with sample words, and it is exactly as
/// tall as that row at every text size, the second line wrapped where the
/// real one wraps, rather than a line of each style.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({
    super.key,
    this.index = 0,
    this.avatar = true,
    this.detail = true,
    this.holds,
  });

  final int index;

  /// Whether the real row starts with an avatar.
  final bool avatar;

  /// Whether the real row has a second line.
  final bool detail;

  /// A real row whose size this one takes, laid out but never shown.
  final Widget? holds;

  @override
  Widget build(BuildContext context) {
    final shape = holds;
    final drawn = _drawn();
    if (shape == null) return drawn;
    return HeldPlace(over: drawn, child: shape);
  }

  Widget _drawn() {
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return RowHairline(
      hasLeading: avatar,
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
              if (avatar) const SkeletonBlock.circle(size: AppSizes.avatarSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeletonText(
                      style: AppTextStyles.bodyStrong,
                      widthFactor: titles[index % titles.length],
                    ),
                    if (detail)
                      SkeletonText(
                        style: AppTextStyles.footnote,
                        widthFactor: details[index % details.length],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
