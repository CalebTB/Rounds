import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shows [compact] when it fits the room it is given, and [large], as wide
/// as the room and up to all its height, when it doesn't (Tip README: at
/// the largest text the bubble takes all the room on its side). Decided by
/// fit, not by a text-size number, in the same frame, from [compact]'s own
/// layout: it fits when its narrowest is no wider than the room and its
/// height at the room's width no taller.
///
/// Only the one shown is painted, tapped and heard.
class TipFit extends MultiChildRenderObjectWidget {
  TipFit({super.key, required Widget compact, required Widget large})
    : super(children: [compact, large]);

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTipFit();
}

class _Slot extends ContainerBoxParentData<RenderBox> {}

/// The render object behind [TipFit].
class RenderTipFit extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Slot>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Slot> {
  /// Whether the last layout showed the large face.
  bool get showsLarge => _large;
  bool _large = false;

  RenderBox get _compact => firstChild!;
  RenderBox get _largeChild => lastChild!;

  RenderBox get _shown => _large ? _largeChild : _compact;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Slot) child.parentData = _Slot();
  }

  bool _fits(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    if (_compact.getMinIntrinsicWidth(double.infinity) > width) return false;
    final height = _compact
        .getDryLayout(BoxConstraints(maxWidth: width))
        .height;
    return height <= constraints.maxHeight;
  }

  @override
  void performLayout() {
    final large = !_fits(constraints);
    if (large != _large) {
      _large = large;
      markNeedsSemanticsUpdate();
    }
    if (_large) {
      _largeChild.layout(
        constraints.tighten(width: constraints.maxWidth),
        parentUsesSize: true,
      );
      _compact.layout(constraints.loosen());
    } else {
      _compact.layout(
        BoxConstraints(maxWidth: constraints.maxWidth),
        parentUsesSize: true,
      );
      _largeChild.layout(constraints.loosen());
    }
    size = constraints.constrain(_shown.size);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    if (_fits(constraints)) {
      return constraints.constrain(
        _compact.getDryLayout(BoxConstraints(maxWidth: constraints.maxWidth)),
      );
    }
    return constraints.tighten(width: constraints.maxWidth).biggest;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.paintChild(_shown, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _shown.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      visitor(_shown);
}
