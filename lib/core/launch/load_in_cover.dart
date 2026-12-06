import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../clock/clock_provider.dart';
import '../config/app_config.dart';
import '../theme/theme.dart';
import '../widgets/brand/mark_colors.dart';
import '../widgets/layout/keep_light.dart';
import '../widgets/motion/reduce_motion.dart';
import 'app_switcher_card.dart';
import 'brought_back.dart';
import 'launch_schedule.dart';
import 'opening_cover.dart';
import 'spinning_mark.dart';

/// Motion 26 · Quick load-in (Dec 5), over the whole app.
///
/// As the app leaves the screen the plum and the joined logo go up, so the
/// app switcher shows Rounds as a plum logo card (on iPhone the phone's
/// own card, `AppSwitcherCard`, as Flutter has stopped drawing by then).
/// Only leaving the screen does this: Control Center, a permission prompt
/// or the share sheet don't hide the app, so nothing goes up.
///
/// Coming back, the logo holds a beat; then, after
/// `AppConfig.loadInAfter` or more away, the overlap opens straight onto
/// the screen you left as the logo fades (`LoadInSchedule`). Under it, or
/// when a push tap or a link brought the app back (`BroughtBack`), or with
/// Reduce Motion on, the plum lifts with the fast crossfade and nothing
/// else plays.
///
/// It takes no taps and says nothing to a screen reader.
class LoadInCover extends ConsumerStatefulWidget {
  const LoadInCover({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LoadInCover> createState() => _LoadInCoverState();
}

enum _Phase { gone, covered, loadingIn, fading }

class _LoadInCoverState extends ConsumerState<LoadInCover>
    with TickerProviderStateMixin {
  late final _load = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: LoadInSchedule.total,
  );
  late final _fade = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: MotionPlan.fade.duration,
  );
  late final _open = LoadInSchedule.open.on(_load, LoadInSchedule.total);
  late final _logoOut = LoadInSchedule.logoOut.on(_load, LoadInSchedule.total);
  late final Animation<double> _fadeOut = CurvedAnimation(
    parent: _fade,
    curve: MotionPlan.fade.curve,
  );

  late final AppLifecycleListener _life;

  _Phase _phase = _Phase.gone;
  DateTime? _leftAt;
  Timer? _hold;
  BroughtBack? _broughtBack;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: _left, onShow: _back);
  }

  /// The app has left the screen: the plum and the logo go up.
  void _left() {
    if (!mounted) return;
    _hold?.cancel();
    _load.value = 0;
    _fade.value = 0;
    _leftAt = ref.read(clockProvider).now();
    setState(() => _phase = _Phase.covered);
  }

  /// The app is back: once the app's own plum is on screen the phone's card
  /// comes down, and after the logo's beat the load-in or the crossfade.
  void _back() {
    final leftAt = _leftAt;
    if (!mounted || leftAt == null || _phase != _Phase.covered) return;
    _leftAt = null;
    final card = ref.read(appSwitcherCardProvider);
    // A frame after the app's plum is drawn, so the card never comes down
    // over the screen as it was when the app left.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance
        ..scheduleFrame()
        ..addPostFrameCallback((_) => card.lift());
    });
    final broughtBack = ref.read(broughtBackProvider)..addListener(_tapped);
    _broughtBack = broughtBack;
    final away = ref.read(clockProvider).now().difference(leftAt);
    _hold = Timer(LoadInSchedule.hold, () => _decide(leftAt, away));
  }

  void _decide(DateTime leftAt, Duration away) {
    if (!mounted || _phase != _Phase.covered) return;
    final quick =
        away < AppConfig.loadInAfter ||
        ref.read(broughtBackProvider).since(leftAt) ||
        ReduceMotion.isOn(context);
    if (quick) {
      _crossfade();
    } else {
      setState(() => _phase = _Phase.loadingIn);
      _load
          .forward(
            from:
                LoadInSchedule.open.start.inMicroseconds /
                LoadInSchedule.total.inMicroseconds,
          )
          .then((_) => _gone());
    }
  }

  /// A push tap or a link while the logo holds or the overlap opens: the
  /// plum just lifts, from where it is.
  void _tapped() {
    if (!mounted) return;
    if (_phase == _Phase.covered || _phase == _Phase.loadingIn) {
      _hold?.cancel();
      _load.stop();
      _crossfade();
    }
  }

  void _crossfade() {
    setState(() => _phase = _Phase.fading);
    _fade.forward().then((_) => _gone());
  }

  void _gone() {
    _broughtBack?.removeListener(_tapped);
    _broughtBack = null;
    if (mounted) setState(() => _phase = _Phase.gone);
  }

  @override
  void dispose() {
    _hold?.cancel();
    _broughtBack?.removeListener(_tapped);
    _life.dispose();
    _load.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_phase != _Phase.gone)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemBars.onPlum,
                  child: KeepLight(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_load, _fade]),
                      builder: (context, _) => OpeningCover(
                        open: _open.value,
                        markOpacity: 1 - _logoOut.value,
                        plum: 1 - _fadeOut.value,
                        mark: SpinningMark.joined(
                          colors: MarkColors.onPlum(context.colors),
                          size: OpeningCover.markSize,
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
}
