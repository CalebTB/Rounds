import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Swaps what a live card shows for [child], keyed by what it is, with
/// Motion 42's crossfade in `durationFast`, the top held.
///
/// What takes the place of a skeleton ([standsIn]) settles (Motion 51 · A
/// card settles into the chat): when it isn't the skeleton's size, as a
/// date poll with fewer days, the room goes from the skeleton's height to
/// its own on Settle in `durationBase`, Motion 21's growth, not in a jump.
/// With Reduce Motion on it takes its size at once and only crossfades.
/// Text never changes size; it is clipped, never scaled.
class CardSettle extends StatefulWidget {
  const CardSettle({super.key, required this.standsIn, required this.child});

  /// Whether [child] is the skeleton.
  final bool standsIn;
  final Widget child;

  @override
  State<CardSettle> createState() => _CardSettleState();
}

class _CardSettleState extends State<CardSettle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: AppDurations.durationBase,
    animationBehavior: ReduceMotion.behavior,
    value: 1,
  );

  late final Animation<double> _size = _run.drive(
    CurveTween(curve: AppEasing.easeSettle),
  );

  final _room = GlobalKey();

  /// The skeleton's height, which the room settles from.
  double _from = 0;

  /// Whether what goes out is the skeleton, which no longer holds the room.
  bool _settling = false;

  @override
  void didUpdateWidget(CardSettle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child.key == widget.child.key) return;
    _settling = oldWidget.standsIn && !widget.standsIn;
    final room = _room.currentContext?.findRenderObject();
    if (!_settling || ReduceMotion.isOn(context) || room is! RenderBox) {
      _run.value = 1;
      return;
    }
    _from = room.size.height;
    _run.forward(from: 0);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return _SettlingRoom(
      key: _room,
      from: _from,
      size: _size,
      child: KeptSwitcher(
        duration: fade.duration,
        switchInCurve: fade.curve,
        switchOutCurve: fade.curve,
        layoutBuilder: _topAligned,
        child: widget.child,
      ),
    );
  }

  /// What goes out under what comes in, both from the top. A skeleton
  /// going out takes no room of its own.
  Widget _topAligned(Widget? current, List<Widget> previous) => Stack(
    alignment: AlignmentDirectional.topCenter,
    clipBehavior: Clip.none,
    children: [
      for (final leaving in previous)
        _settling
            ? Positioned(
                key: leaving.key,
                top: 0,
                left: 0,
                right: 0,
                child: leaving,
              )
            : Positioned(key: leaving.key, child: leaving),
      if (current != null) Positioned(key: current.key, child: current),
    ],
  );
}

/// Takes the room between [from] and its child's own height, by [size],
/// clipping what is past it.
class _SettlingRoom extends SingleChildRenderObjectWidget {
  const _SettlingRoom({
    super.key,
    required this.from,
    required this.size,
    super.child,
  });

  final double from;
  final Animation<double> size;

  @override
  _RenderSettlingRoom createRenderObject(BuildContext context) =>
      _RenderSettlingRoom(from: from, size: size);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSettlingRoom renderObject,
  ) => renderObject.from = from;
}

class _RenderSettlingRoom extends RenderProxyBox {
  _RenderSettlingRoom({required double from, required Animation<double> size})
    : _from = from,
      _size = size;

  double _from;
  set from(double value) {
    if (value == _from) return;
    _from = value;
    markNeedsLayout();
  }

  /// The same run for as long as the widget lives.
  final Animation<double> _size;

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _size.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _size.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  Size _room(BoxConstraints constraints, Size own) => constraints.constrain(
    Size(own.width, lerpDouble(_from, own.height, _size.value)!),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _room(constraints, child?.getDryLayout(constraints) ?? Size.zero);

  @override
  void performLayout() {
    child?.layout(constraints, parentUsesSize: true);
    size = _room(constraints, child?.size ?? Size.zero);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_size.isCompleted) {
      _clip.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }
}
