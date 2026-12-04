import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';

/// A word whose letters rise in one by one (Motion 1, "Name rises in"):
/// each letter starts below its place and clear, and rises as it fades in.
/// Letters only move and fade; they never change size.
///
/// The word is laid out once, as one line of [text] in [style], and drawn
/// once per letter, each copy clipped to its own letter's slice. So the
/// spacing between letters is the word's own, and at rest the slices fit
/// back together into exactly the word as a plain `Text` draws it.
class RisingLetters extends StatelessWidget {
  const RisingLetters({
    super.key,
    required this.text,
    required this.style,
    required this.rises,
  }) : assert(rises.length == text.length);

  final String text;
  final TextStyle style;

  /// One rise per letter, each 0 to 1 on its curve.
  final List<Animation<double>> rises;

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: direction,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    )..layout();
    // Where each letter starts, left to right; the first slice reaches out
    // to the left and the last to the right, so no ink is ever cut off.
    final starts = [
      for (var i = 0; i < text.length; i++)
        painter
            .getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + 1),
            )
            .fold<double?>(null, (left, box) {
              return left == null || box.left < left ? box.left : left;
            }),
    ];
    painter.dispose();
    final word = Text(
      text,
      maxLines: 1,
      textScaler: TextScaler.noScaling,
      style: style,
    );
    return Stack(
      children: [
        // The whole word, unseen, gives the stack its size.
        Opacity(opacity: 0, child: word),
        for (var i = 0; i < text.length; i++)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: rises[i],
              builder: (context, child) {
                final t = rises[i].value;
                return Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, LaunchAmounts.letterDrop * (1 - t)),
                    child: child,
                  ),
                );
              },
              child: ClipRect(
                clipper: _Slice(
                  from: i == 0 ? null : starts[i],
                  to: i == text.length - 1 ? null : starts[i + 1],
                ),
                child: word,
              ),
            ),
          ),
      ],
    );
  }
}

/// One letter's slice of the word: from [from] to [to] across, the open
/// ends reaching out past the word, and well above and below it.
class _Slice extends CustomClipper<Rect> {
  const _Slice({required this.from, required this.to});

  final double? from;
  final double? to;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    from ?? -size.width,
    -size.height,
    to ?? size.width * 2,
    size.height * 2,
  );

  @override
  bool shouldReclip(_Slice old) => old.from != from || old.to != to;
}
