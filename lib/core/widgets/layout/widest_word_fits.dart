import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays [child], wrapping words, out no narrower than its widest word, and
/// when that is wider than the room, shrinks it whole to fit: the text
/// wraps as it would on a wider line and is drawn smaller, so no word
/// breaks inside itself (Sprint 1, decision 28, for words of a line).
///
/// The shrink is layout: it is set by the room it is given, so a motion
/// that moves or turns the text, as Motion 8's flip does, never changes
/// its size.
class WidestWordFits extends SingleChildRenderObjectWidget {
  const WidestWordFits({super.key, required Widget super.child});

  @override
  RenderWidestWordFits createRenderObject(BuildContext context) =>
      RenderWidestWordFits();
}

/// The render object behind [WidestWordFits].
class RenderWidestWordFits extends RenderProxyBox {
  /// How much the child is drawn at, 1 when its widest word fits.
  double get scale => _scale;
  double _scale = 1;

  /// Room left beside the widest word, in logical pixels, for rounding in
  /// the text engine. Not a design value: no board draws it.
  static const double _layoutSlack = 1;

  ({BoxConstraints inner, double scale}) _fit(BoxConstraints constraints) {
    final child = this.child!;
    if (!constraints.hasBoundedWidth) {
      return (inner: constraints, scale: 1);
    }
    final room = constraints.maxWidth;
    final measured = child.getMinIntrinsicWidth(double.infinity);
    if (measured <= 0) return (inner: constraints, scale: 1);
    // The text engine can lay a word out a hair wider than its own measured
    // width (Linux does, by a fraction of a point), and then breaks it.
    // Laying out with this much to spare keeps every word whole.
    final widest = measured + _layoutSlack;
    if (widest <= room) {
      return (inner: constraints, scale: 1);
    }
    final scale = room / widest;
    return (
      inner: BoxConstraints(
        minWidth: math.min(constraints.minWidth / scale, widest),
        maxWidth: widest,
      ),
      scale: scale,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final fit = _fit(constraints);
    return constraints.constrain(child.getDryLayout(fit.inner) * fit.scale);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final fit = _fit(constraints);
    _scale = fit.scale;
    child.layout(fit.inner, parentUsesSize: true);
    size = constraints.constrain(child.size * _scale);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (_scale == 1) {
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
  }
}
