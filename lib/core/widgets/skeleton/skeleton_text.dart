import 'package:material_ui/material_ui.dart';

import 'skeleton_block.dart';

/// One line of text that is on its way: exactly as tall as a line of
/// [style] at the phone's text size, with a block the height of its
/// letters inside, [widthFactor] of the width.
///
/// It grows with the text size the way the real line does, so a skeleton
/// row is the height of the row that replaces it (Loading README, "Match
/// the real layout's row height so nothing jumps").
class SkeletonText extends StatelessWidget {
  const SkeletonText({
    super.key,
    required this.style,
    required this.widthFactor,
  }) : assert(widthFactor > 0 && widthFactor <= 1);

  /// The style of the text that will replace it.
  final TextStyle style;

  /// The share of the width the block takes.
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    );
    final line = painter.preferredLineHeight;
    painter.dispose();
    // The block is the em box of the letters; the line's leading stays
    // empty above and below it, as it would around the words.
    final letters = scaler.scale(style.fontSize!);
    return SizedBox(
      height: line,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: widthFactor,
          child: SkeletonBlock(height: letters),
        ),
      ),
    );
  }
}
