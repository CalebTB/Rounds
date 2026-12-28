import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// [children] side by side, each as wide and as tall as the others, [gap]
/// apart; or one under the other at the full width, when any would have to
/// break its words to fit beside the rest.
class BuyPlanPair extends MultiChildRenderObjectWidget {
  const BuyPlanPair({super.key, required this.gap, required super.children});

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPlanPair(gap, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderPlanPair)
      ..gap = gap
      ..direction = Directionality.of(context);
  }
}

class _Place extends ContainerBoxParentData<RenderBox> {}

class _RenderPlanPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  _RenderPlanPair(this._gap, this._direction);

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  double get _gaps => _gap * math.max(0, childCount - 1);

  double _most(double Function(RenderBox) of) =>
      getChildrenAsList().map(of).fold(0, math.max);

  /// Each one's width side by side in [width], or null when they stack.
  double? _beside(double width) {
    if (childCount == 0) return width;
    final each = (width - _gaps) / childCount;
    final wants = _most((box) => box.getMaxIntrinsicWidth(double.infinity));
    return wants <= each ? each : null;
  }

  double _height(double width) {
    final each = _beside(width);
    if (each != null) return _most((box) => box.getMaxIntrinsicHeight(each));
    return getChildrenAsList().fold(
      _gaps,
      (sum, box) => sum + box.getMaxIntrinsicHeight(width),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _most((box) => box.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _most((box) => box.getMaxIntrinsicWidth(double.infinity)) * childCount +
      _gaps;

  @override
  double computeMinIntrinsicHeight(double width) => _height(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _height(width);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => constraints
      .constrain(Size(constraints.maxWidth, _height(constraints.maxWidth)));

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final boxes = getChildrenAsList();
    final each = _beside(width);
    if (each != null) {
      final tall = _height(width);
      final inOrder = _direction == TextDirection.ltr ? boxes : boxes.reversed;
      var x = 0.0;
      for (final box in inOrder) {
        box.layout(BoxConstraints.tightFor(width: each, height: tall));
        (box.parentData! as _Place).offset = Offset(x, 0);
        x += each + _gap;
      }
      size = constraints.constrain(Size(width, tall));
      return;
    }
    var y = 0.0;
    for (final box in boxes) {
      box.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      (box.parentData! as _Place).offset = Offset(0, y);
      y += box.size.height + _gap;
    }
    size = constraints.constrain(Size(width, y == 0 ? 0 : y - _gap));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
