import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Lays [child] out at its own height, however much room it is given, and
/// tells [onHeight] that height after each layout. It takes no more room
/// than it is given, clipping what doesn't fit, so a part that has
/// outgrown its place shows no overflow while its parent moves it.
///
/// [onHeight] runs during layout: keep the number, and change what is
/// built only after the frame.
class MeasuredHeight extends SingleChildRenderObjectWidget {
  const MeasuredHeight({
    super.key,
    required this.onHeight,
    required super.child,
  });

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasuredHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasuredHeight).onHeight = onHeight;
  }
}

class _RenderMeasuredHeight extends RenderProxyBox {
  _RenderMeasuredHeight(this.onHeight);

  ValueChanged<double> onHeight;
  bool _clips = false;
  final _clip = LayerHandle<ClipRectLayer>();

  BoxConstraints _free(BoxConstraints given) =>
      given.copyWith(minHeight: 0, maxHeight: double.infinity);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final shown = child;
    if (shown == null) return constraints.smallest;
    return constraints.constrain(shown.getDryLayout(_free(constraints)));
  }

  @override
  void performLayout() {
    final shown = child;
    if (shown == null) {
      size = constraints.smallest;
      return;
    }
    shown.layout(_free(constraints), parentUsesSize: true);
    size = constraints.constrain(shown.size);
    _clips = shown.size.height > size.height;
    onHeight(shown.size.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_clips) {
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
