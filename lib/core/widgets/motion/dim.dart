import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Paints its child at a [brightness] below 1, as the boards' CSS
/// `filter: brightness()` does: every colour channel times [brightness].
///
/// At 1 it paints the child as is, with no layer, so a still screen pays
/// nothing for it.
class Dim extends SingleChildRenderObjectWidget {
  const Dim({super.key, required this.brightness, super.child})
    : assert(brightness >= 0 && brightness <= 1);

  final double brightness;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDim(brightness);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderDim).brightness = brightness;
  }
}

/// [Dim] that animates to a new [brightness].
class AnimatedDim extends ImplicitlyAnimatedWidget {
  const AnimatedDim({
    super.key,
    required this.brightness,
    required super.duration,
    super.curve,
    required this.child,
  });

  final double brightness;
  final Widget child;

  @override
  AnimatedWidgetBaseState<AnimatedDim> createState() => _AnimatedDimState();
}

class _AnimatedDimState extends AnimatedWidgetBaseState<AnimatedDim> {
  Tween<double>? _brightness;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _brightness =
        visitor(
              _brightness,
              widget.brightness,
              (value) => Tween<double>(begin: value as double),
            )
            as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) => Dim(
    brightness: _brightness!.evaluate(animation).clamp(0.0, 1.0),
    child: widget.child,
  );
}

/// [Dim] driven by an animation of the brightness.
class DimTransition extends AnimatedWidget {
  const DimTransition({
    super.key,
    required Animation<double> brightness,
    required this.child,
  }) : super(listenable: brightness);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final brightness = (listenable as Animation<double>).value;
    return Dim(brightness: brightness.clamp(0.0, 1.0), child: child);
  }
}

class _RenderDim extends RenderProxyBox {
  _RenderDim(this._brightness);

  double _brightness;

  bool get _dims => _brightness < 1;

  set brightness(double value) {
    if (value == _brightness) return;
    final neededCompositing = alwaysNeedsCompositing;
    _brightness = value;
    if (neededCompositing != alwaysNeedsCompositing) {
      markNeedsCompositingBitsUpdate();
    }
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null && _dims;

  @override
  void paint(PaintingContext context, Offset offset) {
    final shown = child;
    if (shown == null) return;
    if (!_dims) {
      layer = null;
      context.paintChild(shown, offset);
      return;
    }
    final b = _brightness;
    // Red, green and blue each times b; alpha kept.
    layer = context.pushColorFilter(
      offset,
      ColorFilter.matrix(<double>[
        b, 0, 0, 0, 0, //
        0, b, 0, 0, 0, //
        0, 0, b, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      super.paint,
      oldLayer: layer as ColorFilterLayer?,
    );
  }
}
