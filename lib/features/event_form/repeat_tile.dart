import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One Repeats tile in the new sheet look (V2LookRepeats; Motion 19 · Tile
/// pick): at least `row-min` tall and `space-3` in all round, its [title]
/// in `body-strong` over its [note] in `footnote`, centred up and down.
/// Once [picked] the tick ends the title's own row, `space-1` after it,
/// and the note has the full width. It is one of a radio group
/// (`AppTileGrid.exclusive`) and moves as every pick tile does
/// (`AppPickTile`).
///
/// The tick keeps its room while it is hidden, so a pick never moves the
/// title, and a long title or a large text size wraps (between words)
/// beside it rather than running under it.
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
      builder: (context, ink) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space3),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  spacing: AppSpacing.space1,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: ink.ink,
                        ),
                      ),
                    ),
                    TileTick(picked: picked, color: ink.ink),
                  ],
                ),
                Text(
                  note,
                  style: AppTextStyles.footnote.copyWith(color: ink.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
