import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../navigation/app_routes.dart';
import '../theme/theme.dart';
import '../widgets/brand/mark_colors.dart';
import '../widgets/layout/keep_light.dart';
import '../widgets/motion/reduce_motion.dart';
import 'home_mark_finder.dart';
import 'launch_providers.dart';
import 'launch_schedule.dart';
import 'return_cover.dart';

/// The launch, over the whole app for the first moments of a cold start.
///
/// Its first frame is plain plum, as the phone's own launch screen, so the
/// hand-off from it is invisible. Then, once per start of the app:
///
/// - Signed in: Motion 2 · Launch → Home. The circles meet and the overlap
///   pops; while the setup gate is still looking the person up the mark
///   breathes as the loader, at most `ReturnSchedule.holdAtMost`; then it
///   flies onto Home's top bar mark as the plum fades out over Home. When
///   the start lands somewhere else (a setup place, or a push or link's
///   deeper place) the plum just fades out over it.
/// - Signed out, on the phone's first open (`firstOpenProvider`), landing
///   on Welcome: the cover steps aside after the first frame and Welcome
///   plays Motion 1 (`WelcomeIntroSignal`). Landing anywhere else, the
///   plum fades out over it.
/// - Signed out on any later open: no cover; Welcome, on the same plum as
///   the launch screen, shows at once.
///
/// It lives as long as the app does, so coming back from the background,
/// signing in or signing out never plays it again. It takes no taps and
/// says nothing to a screen reader; the screen under it does.
class LaunchCover extends ConsumerStatefulWidget {
  const LaunchCover({super.key, required this.router, required this.child});

  /// The app's router, to know where the start has landed.
  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<LaunchCover> createState() => _LaunchCoverState();
}

enum _Phase { deciding, gathering, leaving, gone }

class _LaunchCoverState extends ConsumerState<LaunchCover>
    with TickerProviderStateMixin {
  late final _gather = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: ReturnSchedule.gather,
  );
  late final _breath = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationLoader ~/ 2,
  );
  late final _leave = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
  );

  late final _circles = ReturnSchedule.circles.on(
    _gather,
    ReturnSchedule.gather,
  );
  late final _lens = LaunchPart(
    ReturnSchedule.lens.start,
    ReturnSchedule.lens.length,
    const Interval(0, 1),
  ).on(_gather, ReturnSchedule.gather);
  late final _flight = ReturnSchedule.flight.on(
    _leave,
    ReturnSchedule.flight.length,
  );
  late final _veil = ReturnSchedule.veil.on(
    _leave,
    ReturnSchedule.flight.length,
  );
  late final _fade = CurvedAnimation(
    parent: _leave,
    curve: MotionPlan.fade.curve,
  );

  _Phase _phase = _Phase.deciding;
  bool _started = false;
  bool _returning = false;
  bool _still = false;
  bool _ready = false;
  bool _departing = false;
  Landing? _landing;
  Timer? _cap;

  GoRouterDelegate get _routes => widget.router.routerDelegate;

  /// Where the start has landed: the screen on top, as a push from a
  /// notification leaves the configuration's own location underneath it.
  String get _path {
    final landed = _routes.currentConfiguration;
    return landed.isEmpty ? '' : landed.last.matchedLocation;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _start();
  }

  void _start() {
    _still = ReduceMotion.isOn(context);
    if (ref.read(currentPersonProvider) == null) {
      _startSignedOut();
      return;
    }
    _returning = true;
    _phase = _Phase.gathering;
    _cap = Timer(ReturnSchedule.holdAtMost, _leaveNow);
    if (_still) _gather.duration = MotionPlan.fade.duration;
    _gather.forward().then((_) => _maybeLeave());
    _routes.addListener(_routeChanged);
    _routeChanged();
  }

  /// Signed out: only the phone's first open plays anything. Its first
  /// frame stays plain plum while the router lands; on Welcome the cover
  /// steps aside as Welcome starts Motion 1 from that same plain plum, and
  /// anywhere else the plum fades out over it.
  void _startSignedOut() {
    if (!ref.read(firstOpenProvider)) {
      _phase = _Phase.gone;
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_path != AppRoutes.welcome) {
        _leaveNow();
        return;
      }
      ref.read(welcomeIntroSignalProvider).arm();
      setState(() => _phase = _Phase.gone);
    });
  }

  void _routeChanged() {
    final path = _path;
    if (path.isEmpty || path == AppRoutes.setup) return;
    _ready = true;
    _maybeLeave();
  }

  /// Once the mark has gathered and the start has landed, it leaves on
  /// the next frame, when the screen under it has laid out.
  void _maybeLeave() {
    if (!mounted || _departing || _phase != _Phase.gathering) return;
    if (!_gather.isCompleted) return;
    if (!_ready) {
      if (!_still && !_breath.isAnimating) _breath.repeat(reverse: true);
      return;
    }
    _departing = true;
    SchedulerBinding.instance.endOfFrame.then((_) => _leaveNow());
  }

  void _leaveNow() {
    if (!mounted || _phase == _Phase.leaving || _phase == _Phase.gone) {
      return;
    }
    _cap?.cancel();
    _routes.removeListener(_routeChanged);
    _breath.stop();
    final landing = _returning && !_still && _path == AppRoutes.home
        ? _findLanding()
        : null;
    _leave.duration = landing == null
        ? MotionPlan.fade.duration
        : ReturnSchedule.flight.length;
    setState(() {
      _phase = _Phase.leaving;
      _landing = landing;
    });
    _leave.forward().then((_) {
      if (mounted) setState(() => _phase = _Phase.gone);
    });
  }

  Landing? _findLanding() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final mark = findHomeMark(context, box);
    return mark == null ? null : Landing.on(mark, box.size);
  }

  @override
  void dispose() {
    _cap?.cancel();
    _routes.removeListener(_routeChanged);
    _gather.dispose();
    _breath.dispose();
    _leave.dispose();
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
                  child: _cover(
                    MarkColors.on(context.colors, context.colors.bg),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// The cover in the light theme in both (Sprint 14), landing on [home],
  /// the mark in the app's own theme.
  Widget _cover(MarkColors home) => KeepLight(
    child: AnimatedBuilder(
      animation: Listenable.merge([_gather, _breath, _leave]),
      builder: (context, _) => _frame(home),
    ),
  );

  Widget _frame(MarkColors home) {
    final leaving = _phase == _Phase.leaving;
    final flying = leaving && _landing != null;
    final fading = leaving && !flying;
    final fade = fading ? _fade.value : 0.0;
    final shown = !_returning ? 0.0 : (_still ? _gather.value : 1.0);
    return ReturnCover(
      plum: flying ? 1 - _veil.value : 1 - fade,
      markOpacity: shown * (1 - fade),
      circles: _still ? 1 : _circles.value,
      lens: _still ? 1 : _lens.value,
      breath: AppEasing.easeGlide.transform(_breath.value),
      flight: flying ? _flight.value : 0,
      home: home,
      landing: _landing,
    );
  }
}
