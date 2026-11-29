import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'one_word_fits.dart';

/// One line of text that ends in "…" when it is longer than its room, as
/// an event card's name and details line do (Card README, "Names truncate
/// with an ellipsis on one line. The meta line truncates from the end").
///
/// A layout that asks for its narrowest width, such as `TextAndEnd`
/// deciding whether a chip fits beside it, reads its widest word, as it
/// would for text that wraps. Flutter's own one-line text gives its whole
/// line instead, so a long name would count as one long word and send the
/// chip under it, and the date tile over it, even at the default size.
///
/// A single word wider than its whole room isn't cut: it shrinks to fit,
/// as `OneWordFits` does (Sprint 1, decision 28).
class OneLineText extends StatelessWidget {
  const OneLineText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (OneWordFits.isOneWord(text)) {
      return OneWordFits(text, style: style);
    }
    return _NarrowestIsWidestWord(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}

/// Lays out its child, a `Text`, as it is, and takes its narrowest width
/// from the same words laid out to wrap.
class _NarrowestIsWidestWord extends SingleChildRenderObjectWidget {
  const _NarrowestIsWidestWord({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNarrowestIsWidestWord();
}

class _RenderNarrowestIsWidestWord extends RenderProxyBox {
  /// The paragraph the `Text` drew, under anything it put around it.
  RenderParagraph? get _paragraph {
    RenderObject? node = child;
    while (node != null && node is! RenderParagraph) {
      node = node is RenderObjectWithChildMixin ? node.child : null;
    }
    return node as RenderParagraph?;
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    final paragraph = _paragraph;
    if (paragraph == null) return super.computeMinIntrinsicWidth(height);
    // The paragraph's own words and style, Bold Text included, with no
    // line limit and no "…": its narrowest is its widest word.
    final painter = TextPainter(
      text: paragraph.text,
      textAlign: paragraph.textAlign,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
      locale: paragraph.locale,
      strutStyle: paragraph.strutStyle,
      textWidthBasis: paragraph.textWidthBasis,
      textHeightBehavior: paragraph.textHeightBehavior,
    )..layout();
    final widest = painter.minIntrinsicWidth;
    painter.dispose();
    return widest;
  }
}
