import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The sideways slide the day columns of a long poll share in Everyone's
/// answers (V2DaysTenGrid; limits-1, Builds 5: "the names stay put while
/// the days slide"). It is one scroll for the whole grid: every row puts
/// its days in an [AnswersSlid] on the offset [builder] is given, so they
/// move together under a finger anywhere on the grid while the names,
/// outside them, stay where they are.
///
/// The days slide freely and stop on a whole day (Motion 75 · Up to 10
/// days): each is [step] from the next. It moves only under a finger, so
/// Reduce Motion leaves it as it is.
class AnswersSlide extends StatelessWidget {
  const AnswersSlide({super.key, required this.step, required this.builder});

  /// From one day's start to the next: a column and its gap.
  final double step;
  final Widget Function(BuildContext context, ViewportOffset days) builder;

  @override
  Widget build(BuildContext context) => Scrollable(
    axisDirection: textDirectionToAxisDirection(Directionality.of(context)),
    physics: _WholeDayPhysics(step: step),
    viewportBuilder: builder,
  );
}

/// Lets go on a whole day: where a fling would come to rest, moved to the
/// nearest day's start, or to the end.
class _WholeDayPhysics extends ClampingScrollPhysics {
  const _WholeDayPhysics({required this.step, super.parent});

  final double step;

  @override
  _WholeDayPhysics applyTo(ScrollPhysics? ancestor) =>
      _WholeDayPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    final free = super.createBallisticSimulation(position, velocity);
    final rest = free?.x(double.infinity) ?? position.pixels;
    final to = _wholeDay(rest, position);
    if ((to - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      to,
      velocity,
      tolerance: tolerance,
    );
  }

  double _wholeDay(double pixels, ScrollMetrics position) {
    if (step <= 0) return pixels;
    final day = (pixels / step).roundToDouble() * step;
    // Past the last whole day there is only the end.
    final last = position.maxScrollExtent;
    final to = last - pixels < (pixels - day).abs() ? last : day;
    return to.clamp(position.minScrollExtent, last);
  }
}

/// One row's days in the grid's slide: [child] is as wide as it likes and
/// shows from [days] on, cut off at this box's own edges. As tall as
/// [child].
class AnswersSlid extends SingleChildRenderObjectWidget {
  const AnswersSlid({super.key, required this.days, required super.child});

  final ViewportOffset days;

  @override
  RenderAnswersSlid createRenderObject(BuildContext context) =>
      RenderAnswersSlid(days: days, textDirection: Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    RenderAnswersSlid renderObject,
  ) {
    renderObject
      ..days = days
      ..textDirection = Directionality.of(context);
  }
}

/// The render object behind [AnswersSlid].
class RenderAnswersSlid extends RenderProxyBox {
  RenderAnswersSlid({
    required ViewportOffset days,
    required TextDirection textDirection,
  }) : _days = days,
       _textDirection = textDirection;

  ViewportOffset _days;
  set days(ViewportOffset value) {
    if (value == _days) return;
    if (attached) _days.removeListener(_slid);
    _days = value;
    if (attached) _days.addListener(_slid);
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsPaint();
  }

  final _clip = LayerHandle<ClipRectLayer>();

  void _slid() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _days.addListener(_slid);
  }

  @override
  void detach() {
    _days.removeListener(_slid);
    super.detach();
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final days = child?.getDryLayout(_loose(constraints)) ?? Size.zero;
    return constraints.constrain(Size(constraints.maxWidth, days.height));
  }

  BoxConstraints _loose(BoxConstraints constraints) => BoxConstraints(
    minHeight: constraints.minHeight,
    maxHeight: constraints.maxHeight,
  );

  @override
  void performLayout() {
    final days = child;
    if (days == null) {
      size = constraints.smallest;
      return;
    }
    days.layout(_loose(constraints), parentUsesSize: true);
    size = constraints.constrain(Size(constraints.maxWidth, days.size.height));
    _days
      ..applyViewportDimension(size.width)
      ..applyContentDimensions(0, math.max(0, days.size.width - size.width));
  }

  /// Where the days are drawn: slid back by as far as the slide has come,
  /// from the other side when the phone reads right to left.
  Offset get _shift {
    final slid = _days.hasPixels ? _days.pixels : 0.0;
    final days = child;
    if (days == null || _textDirection == TextDirection.ltr) {
      return Offset(-slid, 0);
    }
    return Offset(slid - (days.size.width - size.width), 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final days = child;
    if (days == null) return;
    final shift = _shift;
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) => context.paintChild(days, offset + shift),
      oldLayer: _clip.layer,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) => Offset.zero & size;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final days = child;
    if (days == null) return false;
    return result.addWithPaintOffset(
      offset: _shift,
      position: position,
      hitTest: (result, position) => days.hitTest(result, position: position),
    );
  }
}
