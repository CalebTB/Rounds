import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import 'app_push_banner.dart';

/// Where the in-app push banner shows: over [child], at the top, under the
/// status bar, `space-2` from the sides and at most `content-max` wide. One
/// banner at a time; a new one replaces the one showing.
///
/// Motion 9 · Tabs + the bell, "Banner drops in, leaves at 3 s": it drops
/// from 1.4 times its own height above its place on `easeGlide` in
/// `durationBase`, and [PushBannerTiming.showsFor] after it starts it
/// lifts back up as it fades, on the same curve. The board lifts it in
/// 350 ms; the nearest token is `durationBase`. Touching it pauses the
/// wait, swiping it up sends it away, and tapping it opens what it is
/// about. With Reduce Motion on it fades in and out (`MotionPlan.fade`).
///
/// "In-app only": the phone's own banner shows the push when the app is
/// in the background.
class PushBannerHost extends StatefulWidget {
  const PushBannerHost({
    super.key,
    required this.messages,
    required this.child,
  });

  /// The banners to show, as pushes arrive.
  final Stream<AppBannerMessage> messages;
  final Widget child;

  @override
  State<PushBannerHost> createState() => _PushBannerHostState();
}

class _PushBannerHostState extends State<PushBannerHost>
    with TickerProviderStateMixin {
  late final AnimationController _place = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
  );

  /// Runs over the banner's stay; when it completes the banner lifts away.
  late final AnimationController _life =
      AnimationController(
        vsync: this,
        animationBehavior: ReduceMotion.behavior,
        duration: PushBannerTiming.showsFor,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _hide();
      });

  final ValueNotifier<double> _dragged = ValueNotifier(0);
  StreamSubscription<AppBannerMessage>? _heard;
  AppBannerMessage? _current;
  int _turn = 0;
  bool _fades = false;

  @override
  void initState() {
    super.initState();
    _heard = widget.messages.listen(_show);
  }

  @override
  void didUpdateWidget(PushBannerHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.messages != widget.messages) {
      unawaited(_heard?.cancel());
      _heard = widget.messages.listen(_show);
    }
  }

  @override
  void dispose() {
    unawaited(_heard?.cancel());
    _place.dispose();
    _life.dispose();
    _dragged.dispose();
    super.dispose();
  }

  Future<void> _show(AppBannerMessage message) async {
    if (!message.hasWords || !mounted) return;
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
    _life.forward(from: 0);
  }

  Future<void> _hide() async {
    final turn = _turn;
    _life.stop();
    await _leave();
    if (turn == _turn && mounted) setState(() => _current = null);
  }

  Future<void> _leave() async {
    try {
      await _place.reverse().orCancel;
    } on TickerCanceled {
      // A newer banner took over.
    }
  }

  void _open(AppBannerMessage message) {
    message.onOpen();
    _hide();
  }

  void _announce(AppBannerMessage message) {
    final said = [
      message.title,
      message.body,
    ].whereType<String>().where((s) => s.isNotEmpty).join('. ');
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        said,
        Directionality.of(context),
      ),
    );
  }

  void _resume() {
    if (_current != null && !_life.isCompleted) _life.forward();
  }

  @override
  Widget build(BuildContext context) {
    final message = _current;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (message != null)
          Positioned.fill(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.contentMax,
                    ),
                    child: _moving(
                      Listener(
                        onPointerDown: (_) => _life.stop(),
                        onPointerUp: (_) => _resume(),
                        onPointerCancel: (_) => _resume(),
                        child: GestureDetector(
                          onVerticalDragUpdate: (details) => _dragged.value =
                              math.min(0, _dragged.value + details.delta.dy),
                          onVerticalDragEnd: (details) {
                            final up = details.velocity.pixelsPerSecond.dy;
                            if (up < 0 || _dragged.value < 0) {
                              _hide();
                            } else {
                              _dragged.value = 0;
                            }
                          },
                          child: AppPushBanner(
                            message: AppBannerMessage(
                              title: message.title,
                              body: message.body,
                              onOpen: () => _open(message),
                            ),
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

  /// The banner on its way in or out: dropping and lifting as drawn, or
  /// the fast crossfade with Reduce Motion on.
  Widget _moving(Widget banner) {
    final eased = _place.drive(
      CurveTween(curve: _fades ? MotionPlan.fade.curve : AppEasing.easeGlide),
    );
    if (_fades) return FadeTransition(opacity: eased, child: banner);
    return SlideTransition(
      position: eased.drive(
        Tween(
          begin: const Offset(0, -MotionAmounts.toastDrop),
          end: Offset.zero,
        ),
      ),
      child: _LiftFade(
        place: _place,
        child: ValueListenableBuilder<double>(
          valueListenable: _dragged,
          child: banner,
          builder: (context, dragged, child) =>
              Transform.translate(offset: Offset(0, dragged), child: child),
        ),
      ),
    );
  }
}

/// Clear as it lifts away and whole as it drops in: the board's `nLift`
/// fades the banner out on its way up, and its `nDrop` doesn't fade.
class _LiftFade extends AnimatedWidget {
  const _LiftFade({required AnimationController place, required this.child})
    : super(listenable: place);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final place = listenable as AnimationController;
    final lifting = place.status == AnimationStatus.reverse;
    return Opacity(
      opacity: lifting ? AppEasing.easeGlide.transform(place.value) : 1,
      child: child,
    );
  }
}
