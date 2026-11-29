import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Holds the two faces of the match card, one on the other, the full
/// width it is given, and as tall as the face it is turning to: from the
/// [hidden] face's own height to the [revealed] face's as [turned] goes
/// from 0 to 1. So the card grows as it flips, and what sits under it
/// moves smoothly rather than jumping when the faces swap.
///
/// Each face is given the card's height of the moment and draws its own
/// ground to fill it.
class MatchFlipBox extends MultiChildRenderObjectWidget {
  MatchFlipBox({
    super.key,
    required Widget hidden,
    required Widget revealed,
    required this.turned,
  }) : super(children: [hidden, revealed]);

  final double turned;

  @override
  RenderMatchFlipBox createRenderObject(BuildContext context) =>
      RenderMatchFlipBox(turned: turned);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMatchFlipBox renderObject,
  ) {
    renderObject.turned = turned;
  }
}

class _FaceData extends ContainerBoxParentData<RenderBox> {}

/// The render object behind [MatchFlipBox].
class RenderMatchFlipBox extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FaceData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FaceData> {
  RenderMatchFlipBox({required double turned}) : _turned = turned;

  double _turned;
  set turned(double value) {
    if (value == _turned) return;
    _turned = value;
    markNeedsLayout();
  }

  double get _t => _turned.clamp(0.0, 1.0);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FaceData) child.parentData = _FaceData();
  }

  List<RenderBox> get _faces => getChildrenAsList();

  double _between(double hidden, double revealed) =>
      lerpDouble(hidden, revealed, _t)!;

  double _heightAt(double width, double Function(RenderBox, double) of) {
    final faces = _faces;
    return _between(of(faces[0], width), of(faces[1], width));
  }

  @override
  double computeMinIntrinsicWidth(double height) => _faces
      .map((f) => f.getMinIntrinsicWidth(double.infinity))
      .reduce(math.max);

  @override
  double computeMaxIntrinsicWidth(double height) => _faces
      .map((f) => f.getMaxIntrinsicWidth(double.infinity))
      .reduce(math.max);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightAt(width, (face, w) => face.getMinIntrinsicHeight(w));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightAt(width, (face, w) => face.getMaxIntrinsicHeight(w));

  double _widthIn(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? constraints.maxWidth
      : constraints.constrainWidth(computeMaxIntrinsicWidth(double.infinity));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = _widthIn(constraints);
    final height = _heightAt(
      width,
      (face, w) => face.getDryLayout(BoxConstraints.tightFor(width: w)).height,
    );
    return constraints.constrain(Size(width, height));
  }

  @override
  void performLayout() {
    final width = _widthIn(constraints);
    final faces = _faces;
    for (final face in faces) {
      face.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    }
    final height = _between(faces[0].size.height, faces[1].size.height);
    for (final face in faces) {
      face.layout(BoxConstraints.tight(Size(width, height)));
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
