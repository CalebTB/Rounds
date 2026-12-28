import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The heading over one kind of result: its name in `overline`, and at
/// its end "Show all 5" or "Show fewer" when there is one to tap
/// (V2SearchResults, V2SearchAll). When the two don't fit on a line, as
/// at large text, the action goes under the name.
class SearchSectionHeading extends StatelessWidget {
  const SearchSectionHeading({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.centred = false,
    this.announced = false,
  });

  final String title;

  /// "Show all 5" or "Show fewer", or null for neither.
  final String? action;
  final VoidCallback? onAction;

  /// The name and the action sit in the middle of the heading's height,
  /// as V2SearchAll draws "Show fewer", rather than at its foot.
  final bool centred;

  /// Whether a screen reader says the name as it comes, as it does the
  /// first one's when results land.
  final bool announced;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = action;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
      child: Align(
        alignment: centred
            ? AlignmentDirectional.centerStart
            : AlignmentDirectional.bottomStart,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: centred
                  ? WrapCrossAlignment.center
                  : WrapCrossAlignment.end,
              spacing: AppSpacing.space3,
              children: [
                Semantics(
                  header: true,
                  liveRegion: announced,
                  child: Text(
                    title.toUpperCase(),
                    style: AppTextStyles.overline.copyWith(color: c.textMuted),
                  ),
                ),
                if (words != null)
                  TapSlop(
                    child: Pressable(
                      onTap: onAction,
                      child: Text(
                        words,
                        style: AppTextStyles.label.copyWith(color: c.text),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
