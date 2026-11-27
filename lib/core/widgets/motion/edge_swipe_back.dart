import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// On iPhone, a swipe in from the left edge takes a pushed screen back,
/// following the finger, as the standard iOS push does (Motion 10 build
/// notes). On Android the phone's own back gesture does the same job.
///
/// It drives the route through the route's public back-gesture handlers,
/// so the page transition itself stays Motion 10's.
class EdgeSwipeBack<T> extends StatefulWidget {
  const EdgeSwipeBack({super.key, required this.route, required this.child});

  final PageRoute<T> route;
  final Widget child;

  @override
  State<EdgeSwipeBack<T>> createState() => _EdgeSwipeBackState<T>();
}

class _EdgeSwipeBackState<T> extends State<EdgeSwipeBack<T>> {
  late final HorizontalDragGestureRecognizer _drag;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _drag = HorizontalDragGestureRecognizer(debugOwner: this)
      ..onStart = _start
      ..onUpdate = _update
      ..onEnd = _end
      ..onCancel = _cancel;
  }

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  PageRoute<T> get _route => widget.route;

  /// 1 when a drag towards the trailing side means "back".
  double get _towardsBack =>
      Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  void _down(PointerDownEvent event) {
    if (_route.isCurrent && _route.popGestureEnabled) _drag.addPointer(event);
  }

  void _start(DragStartDetails details) {
    _active = true;
    _route.handleStartBackGesture(progress: _route.animation!.value);
  }

  void _update(DragUpdateDetails details) {
    if (!_active) return;
    final width = context.size!.width;
    final moved = _towardsBack * details.primaryDelta! / width;
    final progress = (_route.animation!.value - moved).clamp(0.0, 1.0);
    _route.handleUpdateBackGestureProgress(progress: progress);
  }

  void _end(DragEndDetails details) {
    if (!_active) return;
    _active = false;
    final width = context.size!.width;
    final speed = _towardsBack * details.velocity.pixelsPerSecond.dx / width;
    final goBack = speed.abs() >= GestureAmounts.backFlingWidthsPerSecond
        ? speed > 0
        : _route.animation!.value < GestureAmounts.backPastShare;
    if (goBack) {
      _goBack();
    } else {
      _route.handleCancelBackGesture();
    }
  }

  void _cancel() {
    if (!_active) return;
    _active = false;
    _route.handleCancelBackGesture();
  }

  /// Pops from where the finger left the screen, then ends the gesture once
  /// the screen has gone, so the rest of the way stays in step.
  void _goBack() {
    final navigator = _route.navigator!;
    final animation = _route.animation!;
    navigator.pop();
    if (!animation.isAnimating) {
      navigator.didStopUserGesture();
      return;
    }
    late final AnimationStatusListener finished;
    finished = (_) {
      navigator.didStopUserGesture();
      animation.removeStatusListener(finished);
    };
    animation.addStatusListener(finished);
  }

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.iOS) return widget.child;
    final padding = MediaQuery.paddingOf(context);
    final inset = Directionality.of(context) == TextDirection.rtl
        ? padding.right
        : padding.left;
    final edge = math.max(inset, AppSpacing.space5);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: edge,
          child: Listener(
            onPointerDown: _down,
            behavior: HitTestBehavior.translucent,
          ),
        ),
      ],
    );
  }
}
