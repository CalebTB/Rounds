import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import 'toast_entrance.dart';
import 'toast_message.dart';
import 'toast_view.dart';

/// What a screen uses to show a toast.
abstract interface class ToastController {
  /// Shows [message], replacing any toast already showing.
  void show(AppToastMessage message);

  /// Sends the toast away.
  void hide();
}

/// Where toasts appear: `space-2` above the bottom of this area and its
/// safe inset, `space-4` from the sides, at most `content-max` wide. The
/// app shell puts one around the area above its tab bar; a screen calls
/// `ToastHost.of(context).show(...)`. One toast at a time.
///
/// A toast rises on `easeGlide` in `durationBase` and slides away in
/// `durationFast` (Motion 12 · Hide + undo), or comes in the way its
/// message names (`AppToastMessage.entrance`). Swiping it down dismisses
/// it, and touching it pauses its timer. With Reduce Motion on it fades.
class ToastHost extends StatefulWidget {
  const ToastHost({super.key, required this.child});

  final Widget child;

  static ToastController of(BuildContext context) =>
      context.findAncestorStateOfType<_ToastHostState>()!;

  /// The nearest host, or null when there is none, for a shared component
  /// that may sit outside one.
  static ToastController? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<_ToastHostState>();

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost>
    with TickerProviderStateMixin
    implements ToastController {
  // Motion 12 draws the toast rising in 400 ms and leaving in 300 ms; the
  // nearest tokens are durationBase and durationFast.
  late final AnimationController _place = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
    reverseDuration: AppDurations.durationFast,
  );

  /// Runs over the toast's lifetime; when it completes the toast leaves.
  late final AnimationController _life =
      AnimationController(vsync: this, animationBehavior: ReduceMotion.behavior)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) hide();
        });

  late final Animation<double> _timeLeft = ReverseAnimation(_life);
  final ValueNotifier<double> _dragged = ValueNotifier(0);
  AppToastMessage? _current;
  int _turn = 0;
  bool _fades = false;

  @override
  void dispose() {
    _place.dispose();
    _life.dispose();
    _dragged.dispose();
    super.dispose();
  }

  @override
  Future<void> show(AppToastMessage message) async {
    final turn = ++_turn;
    _life.stop();
    if (_current != null) {
      await _leave();
      if (turn != _turn || !mounted) return;
    }
    _fades = ReduceMotion.isOn(context);
    _place.duration = _fades
        ? MotionPlan.fade.duration
        : AppDurations.durationBase;
    _dragged.value = 0;
    setState(() => _current = message);
    _announce(message);
    unawaited(_place.forward(from: 0));
    final lifetime = message.lifetime;
    if (lifetime != null) {
      _life
        ..duration = lifetime
        ..forward(from: 0);
    } else {
      _life.value = 0;
    }
  }

  @override
  Future<void> hide() async {
    final turn = _turn;
    _life.stop();
    await _leave();
    if (turn == _turn && mounted) setState(() => _current = null);
  }

  Future<void> _leave() async {
    try {
      await _place.reverse().orCancel;
    } on TickerCanceled {
      // A newer toast took over.
    }
  }

  void _announce(AppToastMessage message) {
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message.message,
        Directionality.of(context),
        assertiveness: message.kind == AppToastKind.problem
            ? Assertiveness.assertive
            : Assertiveness.polite,
      ),
    );
  }

  void _act(AppToastMessage message) {
    message.onAction?.call();
    hide();
  }

  void _resume() {
    if (_current?.lifetime != null && !_life.isCompleted) _life.forward();
  }

  @override
  Widget build(BuildContext context) {
    final message = _current;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (message != null)
          // The whole area, so a toast at large text grows no taller than
          // it; the toast sits at its bottom and lets taps around it
          // through.
          Positioned.fill(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space4,
                  AppSpacing.space2,
                  AppSpacing.space4,
                  AppSpacing.space2,
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.contentMax,
                    ),
                    child: _moving(
                      message,
                      Listener(
                        onPointerDown: (_) => _life.stop(),
                        onPointerUp: (_) => _resume(),
                        onPointerCancel: (_) => _resume(),
                        child: GestureDetector(
                          onVerticalDragUpdate: (details) => _dragged.value =
                              math.max(0, _dragged.value + details.delta.dy),
                          onVerticalDragEnd: (details) {
                            final down = details.velocity.pixelsPerSecond.dy;
                            if (down > 0 || _dragged.value > 0) {
                              hide();
                            } else {
                              _dragged.value = 0;
                            }
                          },
                          child: AppToastView(
                            message: message,
                            onAction: () => _act(message),
                            timeLeft: _timeLeft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _moving(AppToastMessage message, Widget toast) {
    if (_fades) {
      return FadeTransition(
        opacity: _place.drive(CurveTween(curve: MotionPlan.fade.curve)),
        child: toast,
      );
    }
    return ToastEntranceMotion(
      entrance: message.entrance,
      place: _place,
      child: ValueListenableBuilder<double>(
        valueListenable: _dragged,
        child: toast,
        builder: (context, dragged, child) =>
            Transform.translate(offset: Offset(0, dragged), child: child),
      ),
    );
  }
}
