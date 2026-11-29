import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// A field's typed value: one line, which scrolls sideways in the box
/// rather than wrap, so a word of it is never broken.
///
/// Flutter reports such a line as narrow as its whole value. With [counts],
/// a layout asking how narrow the field can be is told that, as for a day
/// or a year (`FieldRow`). Without it, the layout is told nothing of the
/// value, only of the field's other words, its label and the line under
/// it, so typing never moves the field: the first name beside the avatar
/// (`TextAndEnd`).
class FieldValueLine extends SingleChildRenderObjectWidget {
  const FieldValueLine({super.key, required this.counts, required Widget input})
    : super(child: input);

  /// Whether the value's width counts when a layout asks how narrow the
  /// field can be.
  final bool counts;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFieldValueLine(counts);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderFieldValueLine).counts = counts;
  }
}

class _RenderFieldValueLine extends RenderProxyBox {
  _RenderFieldValueLine(this._counts);

  bool _counts;

  set counts(bool value) {
    if (value == _counts) return;
    _counts = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _counts ? super.computeMinIntrinsicWidth(height) : 0;
}
