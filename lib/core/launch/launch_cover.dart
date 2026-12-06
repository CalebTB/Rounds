import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../navigation/app_routes.dart';
import '../theme/launch_amounts.dart';
import '../theme/theme.dart';
import '../widgets/brand/mark_colors.dart';
import '../widgets/layout/keep_light.dart';
import '../widgets/motion/reduce_motion.dart';
import 'launch_check.dart';
import 'launch_check_notifier.dart';
import 'launch_providers.dart';
import 'launch_schedule.dart';
import 'opening_cover.dart';
import 'spinning_mark.dart';
import 'start_up_arrival.dart';

/// The launch, over the whole app for the first moments of a cold start.
///
/// Its first frame is plain plum, as the phone's own launch screen, so the
/// hand-off from it is invisible. Then, once per start of the app:
///
/// - Signed in: Motion 25 · Starting up (Dec 5; it replaces Motion 2). The
///   two small circles spin, one turn per `durationLoader`, until the app
///   is ready: the start has landed past the setup check and, landing on
///   Home, Home's first read is in (`StartUpArrival.home`). Never less
///   than one turn, and no turn starts after `StartUpSchedule.holdAtMost`.
///   Then, as the last turn ends, the circles join on one more eased turn,
///   the lens pops, and the overlap opens onto the screen as the logo
///   fades. As it opens, Home's arrival plays under it
///   (`StartUpArrival.go`). Landing elsewhere, as from a push or a link,
///   it opens onto that screen.
/// - Signed out, on the phone's first open (`firstOpenProvider`), landing
///   on Welcome: the cover steps aside after the first frame and Welcome
///   plays Motion 1, which opens with the same spin (`WelcomeIntroSignal`).
///   Landing anywhere else, the plum fades out over it.
/// - Signed out on any later open: no cover; Welcome, on the same plum as
///   the launch screen, shows at once.
///
/// With Reduce Motion on nothing spins: the joined logo sits still until
/// the app is ready, then the plum crossfades away.
///
/// It lives as long as the app does, so signing in or out never plays it
/// again; coming back from the background is Motion 26's (`LoadInCover`).
/// It takes no taps and says nothing to a screen reader; the screen under
/// it does.
class LaunchCover extends ConsumerStatefulWidget {
  const LaunchCover({super.key, required this.router, required this.child});

  /// The app's router, to know where the start has landed.
  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<LaunchCover> createState() => _LaunchCoverState();
}

enum _Phase { deciding, spinning, finishing, fading, gone }

class _LaunchCoverState extends ConsumerState<LaunchCover>
    with TickerProviderStateMixin {
  late final _appear = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: StartUpSchedule.appear.length,
  );
  late final _spin = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: StartUpSchedule.turn,
  );
  late final _finish = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: StartUpSchedule.finish,
  );
  late final _fade = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: MotionPlan.fade.duration,
  );

  late final Animation<double> _popIn = CurvedAnimation(
    parent: _appear,
    curve: StartUpSchedule.appear.curve,
  );
  late final _join = _part(StartUpSchedule.join);
  late final _rest = _part(StartUpSchedule.rest);
  late final _lens = LaunchPart(
    StartUpSchedule.lens.start,
    StartUpSchedule.lens.length,
    const Interval(0, 1),
  ).on(_finish, StartUpSchedule.finish);
  late final _open = _part(StartUpSchedule.open);
  late final _logoOut = _part(StartUpSchedule.logoOut);
  late final Animation<double> _fadeOut = CurvedAnimation(
    parent: _fade,
    curve: MotionPlan.fade.curve,
  );

  late final StartUpArrival _arrival;

  _Phase _phase = _Phase.deciding;
  bool _started = false;
  bool _still = false;
  bool _capped = false;
  bool _signedIn = false;
  bool _cued = false;
  Timer? _cap;
  ProviderSubscription<LaunchCheck>? _check;

  Animation<double> _part(LaunchPart part) =>
      part.on(_finish, StartUpSchedule.finish);

  GoRouterDelegate get _routes => widget.router.routerDelegate;

  /// Where the start has landed: the screen on top, as a push from a
  /// notification leaves the configuration's own location underneath it.
  String get _path {
    final landed = _routes.currentConfiguration;
    return landed.isEmpty ? '' : landed.last.matchedLocation;
  }

  /// The start has landed past the setup check and the launch's own
  /// checks and, on Home, Home's first read is in; or it has landed on No
  /// connection or Update required; or the spin has run as long as it may.
  bool get _ready {
    if (_capped) return true;
    final path = _path;
    if (path == AppRoutes.noConnection || path == AppRoutes.updateRequired) {
      return true;
    }
    if (ref.read(launchCheckProvider) == LaunchCheck.checking) return false;
    if (path.isEmpty || path == AppRoutes.setup) return false;
    return path != AppRoutes.home || _arrival.home.value;
  }

  @override
  void initState() {
    super.initState();
    _arrival = ref.read(startUpArrivalProvider);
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
    if (!ref.read(startUpMotionProvider)) {
      _phase = _Phase.gone;
      return;
    }
    _signedIn = true;
    _arrival.arm();
    _phase = _Phase.spinning;
    _cap = Timer(StartUpSchedule.holdAtMost - StartUpSchedule.turn, () {
      _capped = true;
      _readyChanged();
    });
    _routes.addListener(_readyChanged);
    _arrival.home.addListener(_readyChanged);
    _check = ref.listenManual(launchCheckProvider, (_, _) => _readyChanged());
    if (_still) {
      // Nothing spins; it may be ready already.
      SchedulerBinding.instance.addPostFrameCallback((_) => _readyChanged());
      return;
    }
    _appear.forward();
    _spin.forward().then(_turned);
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
        _fadeAway();
        return;
      }
      ref.read(welcomeIntroSignalProvider).arm();
      setState(() => _phase = _Phase.gone);
    });
  }

  /// With Reduce Motion on, ready means go. Spinning, the turn under way
  /// finishes first ([_turned]).
  void _readyChanged() {
    if (!mounted || _phase != _Phase.spinning || !_still) return;
    if (_ready) _fadeAway();
  }

  /// A loading turn has ended: once ready, the finish plays from here, so
  /// it always follows at least one whole turn; until then, another turn.
  void _turned(void _) {
    if (!mounted || _phase != _Phase.spinning) return;
    if (_ready) {
      _finishNow();
    } else {
      _spin.forward(from: 0).then(_turned);
    }
  }

  void _stopListening() {
    _cap?.cancel();
    _routes.removeListener(_readyChanged);
    _arrival.home.removeListener(_readyChanged);
    _check?.close();
  }

  void _finishNow() {
    _stopListening();
    _finish.addListener(_cueAtOpening);
    setState(() => _phase = _Phase.finishing);
    _finish.forward().then((_) => _gone());
  }

  /// Home's arrival starts as the overlap starts to open.
  void _cueAtOpening() {
    if (_open.value > 0) _cue();
  }

  void _cue() {
    if (_cued || !_signedIn) return;
    _cued = true;
    _arrival.go();
  }

  /// The fast crossfade: Reduce Motion's whole launch, and a signed-out
  /// first open that lands off Welcome.
  void _fadeAway() {
    if (!mounted || _phase == _Phase.fading || _phase == _Phase.gone) return;
    _stopListening();
    _cue();
    setState(() => _phase = _Phase.fading);
    _fade.forward().then((_) => _gone());
  }

  void _gone() {
    _cue();
    if (mounted) setState(() => _phase = _Phase.gone);
  }

  @override
  void dispose() {
    _stopListening();
    _finish.removeListener(_cueAtOpening);
    _appear.dispose();
    _spin.dispose();
    _finish.dispose();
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
                      animation: Listenable.merge([
                        _appear,
                        _spin,
                        _finish,
                        _fade,
                      ]),
                      builder: (context, _) => _frame(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// One frame of the cover, in the light theme.
  Widget _frame(BuildContext context) {
    final colors = MarkColors.onPlum(context.colors);
    const size = OpeningCover.markSize;
    switch (_phase) {
      case _Phase.deciding:
        return const OpeningCover(mark: SizedBox.shrink());
      case _Phase.spinning:
        return OpeningCover(
          mark: _still
              ? SpinningMark.joined(colors: colors, size: size)
              : SpinningMark(
                  colors: colors,
                  size: size,
                  appear: _popIn.value,
                  turn: _spin.value,
                ),
        );
      case _Phase.finishing:
        return OpeningCover(
          open: _open.value,
          openFrom: LaunchAmounts.startUpOpeningFromPerAvatar,
          markOpacity: 1 - _logoOut.value,
          mark: SpinningMark(
            colors: colors,
            size: size,
            turn: _rest.value,
            join: _join.value,
            lens: _lens.value,
          ),
        );
      case _Phase.fading:
        return OpeningCover(
          plum: 1 - _fadeOut.value,
          mark: _signedIn
              ? SpinningMark.joined(colors: colors, size: size)
              : const SizedBox.shrink(),
        );
      case _Phase.gone:
        return const SizedBox.shrink();
    }
  }
}
