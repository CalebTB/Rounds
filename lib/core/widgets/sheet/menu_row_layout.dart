import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What leads an `AppMenuRow`, then the rest of the row, [gap] apart.
///
/// [body] takes the width [lead] leaves and is at least as tall as it, so
/// the body's top edge is the row's whatever leads the row: its line sits
/// on the row's top edge under a mark taller than the words too. [lead] is
/// centred on the row's height.
///
/// It needs a bounded width, as a row in a list has.
class MenuRowLayout extends MultiChildRenderObjectWidget {
  MenuRowLayout({
    super.key,
    required Widget lead,
    required Widget body,
    required this.gap,
  }) : super(children: [lead, body]);

  final double gap;

  @override
  RenderMenuRowLayout createRenderObject(BuildContext context) =>
      RenderMenuRowLayout(gap: gap, textDirection: Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMenuRowLayout renderObject,
  ) {
    renderObject
      ..gap = gap
      ..textDirection = Directionality.of(context);
  }
}

class _Part extends ContainerBoxParentData<RenderBox> {}

/// The render object behind [MenuRowLayout].
class RenderMenuRowLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Part>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Part> {
  RenderMenuRowLayout({
    required double gap,
    required TextDirection textDirection,
  }) : _gap = gap,
       _textDirection = textDirection;

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _lead => firstChild!;
  RenderBox get _body => childAfter(firstChild!)!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Part) child.parentData = _Part();
  }

  /// The body's constraints beside a lead of [lead] size.
  BoxConstraints _bodyRoom(BoxConstraints constraints, Size lead) {
    final width = math.max(0.0, constraints.maxWidth - lead.width - _gap);
    final least = math.max(lead.height, constraints.minHeight);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      minHeight: math.min(least, constraints.maxHeight),
      maxHeight: constraints.maxHeight,
    );
  }

  BoxConstraints _leadRoom(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  double computeMinIntrinsicWidth(double height) =>
      _lead.getMinIntrinsicWidth(double.infinity) +
      _gap +
      _body.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _lead.getMaxIntrinsicWidth(double.infinity) +
      _gap +
      _body.getMaxIntrinsicWidth(height);

  double _bodyWidth(double width) =>
      math.max(0, width - _lead.getMaxIntrinsicWidth(double.infinity) - _gap);

  @override
  double computeMinIntrinsicHeight(double width) => math.max(
    _lead.getMinIntrinsicHeight(double.infinity),
    _body.getMinIntrinsicHeight(_bodyWidth(width)),
  );

  @override
  double computeMaxIntrinsicHeight(double width) => math.max(
    _lead.getMaxIntrinsicHeight(double.infinity),
    _body.getMaxIntrinsicHeight(_bodyWidth(width)),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final lead = _lead.getDryLayout(_leadRoom(constraints));
    final body = _body.getDryLayout(_bodyRoom(constraints, lead));
    return constraints.constrain(Size(constraints.maxWidth, body.height));
  }

  @override
  void performLayout() {
    assert(constraints.hasBoundedWidth, 'A menu row needs a bounded width.');
    final lead = _lead;
    final body = _body;
    lead.layout(_leadRoom(constraints), parentUsesSize: true);
    body.layout(_bodyRoom(constraints, lead.size), parentUsesSize: true);
    size = constraints.constrain(Size(constraints.maxWidth, body.size.height));
    final leadTop = (size.height - lead.size.height) / 2;
    final ltr = _textDirection == TextDirection.ltr;
    (lead.parentData! as _Part).offset = Offset(
      ltr ? 0 : size.width - lead.size.width,
      leadTop,
    );
    (body.parentData! as _Part).offset = Offset(
      ltr ? size.width - body.size.width : 0,
      0,
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
