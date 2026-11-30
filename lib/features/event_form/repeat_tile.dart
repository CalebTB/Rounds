import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One Repeats tile (MvpCreateRepeats; Motion 19 · Tile pick): at least
/// `button-lg` and `space-6` tall, its [title] in `body-strong` over its
/// [note] in `footnote`, both at the bottom, `space-3` by `space-4` in,
/// and once [picked] the tick in its top corner, `space-3` in. It is one of
/// a radio group (`AppTileGrid.exclusive`) and moves as every pick tile
/// does (`AppPickTile`).
///
/// The title keeps clear of the tick's corner by keeping room at its end,
/// not above it, so the tile is the board's height and a long title or a
/// large text size wraps (between words) rather than running under it.
class RepeatTile extends StatelessWidget {
  const RepeatTile({
    super.key,
    required this.title,
    required this.note,
    required this.picked,
    required this.onTap,
  });

  final String title;
  final String note;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPickTile(
      picked: picked,
      exclusive: true,
      onTap: onTap,
      builder: (context, ink) => Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.buttonLg + AppSpacing.space6,
            ),
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space4,
                  vertical: AppSpacing.space3,
                ),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Room at the title's end for the tick's corner: it
                      // ends `space-1` short of the tick (`space-3` in,
                      // `icon-sm` wide), so it wraps before running
                      // under it, and the tile keeps the board's height.
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSizes.iconSm,
                        ),
                        child: Text(
                          title,
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: ink.ink,
                          ),
                        ),
                      ),
                      Text(
                        note,
                        style: AppTextStyles.footnote.copyWith(
                          color: ink.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: AppSpacing.space3,
            end: AppSpacing.space3,
            child: TileTick(picked: picked, color: ink.ink),
          ),
        ],
      ),
    );
  }
}
