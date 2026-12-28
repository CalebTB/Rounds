import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// A small drawing of a screen in a theme, at the start of its row in the
/// picker (V2ThemePick): a card on the theme's `surface` with an event's
/// `coral` tile and two lines of text, over a `plum` button, a `fill`
/// button and a `lavender` dot. It is drawn in the colours around it, so
/// its row wears the theme it shows.
class GroupThemePreview extends StatelessWidget {
  const GroupThemePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadii.radiusSm);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: c.outline),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.surface, borderRadius: radius),
        child: SizedBox.fromSize(
          size: GroupThemeAmounts.preview,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: GroupThemeAmounts.previewTileGap,
                  children: [
                    _Piece(
                      GroupThemeAmounts.previewTile,
                      c.coral,
                      radius: GroupThemeAmounts.previewTileRadius,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.space1,
                      children: [
                        _Piece(GroupThemeAmounts.previewTitle, c.text),
                        _Piece(GroupThemeAmounts.previewLine, c.textSubtle),
                      ],
                    ),
                  ],
                ),
                Row(
                  spacing: AppSpacing.space1,
                  children: [
                    _Piece(GroupThemeAmounts.previewButton, c.plum),
                    _Piece(GroupThemeAmounts.previewQuiet, c.fill),
                    _Piece(GroupThemeAmounts.previewDot, c.lavender),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One plain shape in the drawing.
class _Piece extends StatelessWidget {
  const _Piece(this.size, this.color, {this.radius = AppRadii.radiusPill});

  final Size size;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}
