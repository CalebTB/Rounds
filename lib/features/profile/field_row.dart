import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Fields side by side, each taking its [weights] share of the width, as
/// MvpProfile's birthday grid draws them, when every field has room for
/// its label and value. When one hasn't, the first field takes a line of
/// its own and the rest share the next; when even that is too tight, each
/// field takes its own line. Lines are [gap] apart, as the fields are.
///
/// So the birthday holds on the smallest phone and at the largest text
/// size without cutting a label or a value short.
class FieldRow extends MultiChildRenderObjectWidget {
  const FieldRow({
    super.key,
    required this.weights,
    required this.gap,
    required super.children,
  }) : assert(weights.length == children.length);

  final List<double> weights;
  final double gap;

  @override
  RenderFieldRow createRenderObject(BuildContext context) => RenderFieldRow(
    weights: weights,
    gap: gap,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderFieldRow renderObject) {
    renderObject
      ..weights = weights
      ..gap = gap
      ..textDirection = Directionality.of(context);
  }
}

class _FieldRowParentData extends ContainerBoxParentData<RenderBox> {}

class RenderFieldRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FieldRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FieldRowParentData> {
  RenderFieldRow({
    required List<double> weights,
    required double gap,
    required TextDirection textDirection,
  }) : _weights = weights,
       _gap = gap,
       _textDirection = textDirection;

  List<double> _weights;
  set weights(List<double> value) {
    if (listEquals(value, _weights)) return;
    _weights = value;
    markNeedsLayout();
  }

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

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FieldRowParentData) {
      child.parentData = _FieldRowParentData();
    }
  }

  List<RenderBox> get _fields => [
    for (var child = firstChild; child != null; child = childAfter(child))
      child,
  ];

  double _weight(int index) => index < _weights.length ? _weights[index] : 1;

  /// Which fields go on which line in [width]: all on one, else the first
  /// alone and the rest on one, else one each.
  List<List<int>> _lines(List<RenderBox> fields, double width) {
    final all = [for (var i = 0; i < fields.length; i++) i];
    final tries = [
      [all],
      if (all.length > 2) [all.take(1).toList(), all.skip(1).toList()],
    ];
    for (final lines in tries) {
      if (lines.every((line) => _fits(fields, line, width))) return lines;
    }
    return [
      for (final i in all) [i],
    ];
  }

  bool _fits(List<RenderBox> fields, List<int> line, double width) {
    final shares = _shares(line, width);
    for (var j = 0; j < line.length; j++) {
      final least = fields[line[j]].getMinIntrinsicWidth(double.infinity);
      if (least > shares[j]) return false;
    }
    return true;
  }

  List<double> _shares(List<int> line, double width) {
    final total = line.fold<double>(0, (sum, i) => sum + _weight(i));
    final free = math.max(0.0, width - _gap * (line.length - 1));
    return [for (final i in line) free * _weight(i) / total];
  }

  double _widthFor(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : getMaxIntrinsicWidth(double.infinity);

  Size _arrange(
    BoxConstraints constraints,
    ChildLayouter layoutChild, {
    required bool place,
  }) {
    final fields = _fields;
    final width = _widthFor(constraints);
    final lines = _lines(fields, width);
    var top = 0.0;
    for (var l = 0; l < lines.length; l++) {
      final line = lines[l];
      final shares = _shares(line, width);
      var start = 0.0;
      var tallest = 0.0;
      for (var j = 0; j < line.length; j++) {
        final field = fields[line[j]];
        final size = layoutChild(
          field,
          BoxConstraints.tightFor(width: shares[j]),
        );
        if (place) {
          final left = _textDirection == TextDirection.rtl
              ? width - start - shares[j]
              : start;
          (field.parentData! as _FieldRowParentData).offset = Offset(left, top);
        }
        tallest = math.max(tallest, size.height);
        start += shares[j] + _gap;
      }
      top += tallest + (l < lines.length - 1 ? _gap : 0);
    }
    return constraints.constrain(Size(width, top));
  }

  double _height(double width, double Function(RenderBox, double) heightOf) {
    final fields = _fields;
    if (fields.isEmpty) return 0;
    final lines = _lines(fields, width);
    var total = _gap * (lines.length - 1);
    for (final line in lines) {
      final shares = _shares(line, width);
      var tallest = 0.0;
      for (var j = 0; j < line.length; j++) {
        tallest = math.max(tallest, heightOf(fields[line[j]], shares[j]));
      }
      total += tallest;
    }
    return total;
  }

  @override
  void performLayout() {
    size = _arrange(constraints, ChildLayoutHelper.layoutChild, place: true);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _arrange(constraints, ChildLayoutHelper.dryLayoutChild, place: false);

  @override
  double computeMinIntrinsicWidth(double height) => _fields.fold(
    0,
    (widest, field) =>
        math.max(widest, field.getMinIntrinsicWidth(double.infinity)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) {
    final fields = _fields;
    return fields.fold<double>(
          0,
          (sum, field) => sum + field.getMaxIntrinsicWidth(double.infinity),
        ) +
        _gap * math.max(0, fields.length - 1);
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, (field, share) => field.getMinIntrinsicHeight(share));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, (field, share) => field.getMaxIntrinsicHeight(share));

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
