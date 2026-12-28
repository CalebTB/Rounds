import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Grows from [from] tall to its child's own height on `ease-settle` in
/// `duration-base`, what is under it moving down (Motion 67, "The plum
/// grows down"). The child keeps its own height all along, and what doesn't
/// fit yet isn't drawn. With Reduce Motion on it starts at its full height.
class ThanksGrows extends StatelessWidget {
  const ThanksGrows({super.key, required this.from, required this.child});

  final double from;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(begin: ReduceMotion.isOn(context) ? 1 : 0, end: 1),
    duration: AppDurations.durationBase,
    curve: AppEasing.easeSettle,
    builder: (context, grown, child) =>
        _Grown(from: from, grown: grown, child: child!),
    child: child,
  );
}

class _Grown extends SingleChildRenderObjectWidget {
  const _Grown({required this.from, required this.grown, required super.child});

  final double from;
  final double grown;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGrown(from, grown);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGrown)
      ..from = from
      ..grown = grown;
  }
}

class _RenderGrown extends RenderProxyBox {
  _RenderGrown(this._from, this._grown);

  double _from;
  set from(double value) {
    if (value == _from) return;
    _from = value;
    markNeedsLayout();
  }

  double _grown;
  set grown(double value) {
    if (value == _grown) return;
    _grown = value;
    markNeedsLayout();
  }

  final _clip = LayerHandle<ClipRectLayer>();

  double _tall(double own) => lerpDouble(_from, own, _grown)!;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _tall(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _tall(super.computeMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final own = super.computeDryLayout(constraints);
    return constraints.constrain(Size(own.width, _tall(own.height)));
  }

  @override
  void performLayout() {
    final box = child!
      ..layout(
        constraints.copyWith(minHeight: 0, maxHeight: double.infinity),
        parentUsesSize: true,
      );
    size = constraints.constrain(Size(box.size.width, _tall(box.size.height)));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_grown >= 1) {
      _clip.layer = null;
      return super.paint(context, offset);
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
