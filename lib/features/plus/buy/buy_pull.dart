import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// How far down the screen has been pulled, in points. A finger moves it
/// with [take]; [letGo] closes the screen or sends it back up.
class BuyPull extends ChangeNotifier {
  BuyPull({required TickerProvider vsync, required this.onClose})
    : _back = AnimationController(
        vsync: vsync,
        animationBehavior: ReduceMotion.behavior,
      ) {
    _back.addListener(() => _set(_from * (1 - _eased.value)));
  }

  /// Pulled far enough, or flicked down: the screen goes on down from
  /// where it is.
  final VoidCallback onClose;

  /// How it goes back up, which follows the phone's Reduce Motion.
  MotionPlan plan = MotionPlan.fade;

  final AnimationController _back;
  late final CurvedAnimation _eased = CurvedAnimation(
    parent: _back,
    curve: AppEasing.easeSettle,
  );
  double _from = 0;

  double get down => _down;
  double _down = 0;

  void _set(double down) {
    if (down == _down) return;
    _down = down;
    notifyListeners();
  }

  /// The finger moved [delta] down. Takes what moves the screen, and gives
  /// back what is left for the words to scroll by: all of it until they are
  /// [atTop].
  double take(double delta, {required bool atTop}) {
    if (_down == 0 && (delta <= 0 || !atTop)) return delta;
    _back.stop();
    final to = _down + delta;
    _set(to < 0 ? 0 : to);
    return to < 0 ? to : 0;
  }

  /// The finger left, moving down at [speed] points a second.
  void letGo(double speed) {
    if (_down == 0 || _back.isAnimating) return;
    final closes =
        _down > PlusBuyAmounts.pullCloses ||
        (_down > PlusBuyAmounts.flickCloses &&
            speed > PlusBuyAmounts.flickSpeed);
    if (closes) return onClose();
    _from = _down;
    _back.duration = plan.duration;
    unawaited(_back.forward(from: 0));
  }

  @override
  void dispose() {
    _eased.dispose();
    _back.dispose();
    super.dispose();
  }
}

/// The whole Buy screen, moved down with the finger by [pull] (Motion 66,
/// "Pulled down, it follows the finger, as Motion 53's photo does"). The
/// page under it shows while it is down.
class BuyPulled extends StatefulWidget {
  const BuyPulled({super.key, required this.pull, required this.child});

  final BuyPull pull;
  final Widget child;

  @override
  State<BuyPulled> createState() => _BuyPulledState();
}

class _BuyPulledState extends State<BuyPulled> {
  ModalRoute<Object?>? _route;
  bool _uncovers = false;

  @override
  void initState() {
    super.initState();
    widget.pull.addListener(_uncover);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    widget.pull.plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
  }

  /// A route that covers the screen keeps the page under it from being
  /// drawn. While this one is pulled down it doesn't cover it.
  void _uncover() {
    final uncovers = widget.pull.down > 0;
    if (uncovers == _uncovers) return;
    _uncovers = uncovers;
    final route = _route;
    // One on its way in or out sees to it itself.
    if (route == null || !(route.animation?.isCompleted ?? false)) return;
    route.overlayEntries.firstOrNull?.opaque = !uncovers;
  }

  @override
  void dispose() {
    widget.pull.removeListener(_uncover);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.pull,
    builder: (context, child) =>
        Transform.translate(offset: Offset(0, widget.pull.down), child: child),
    child: widget.child,
  );
}

/// What scrolls on the Buy screen. At its top, pulled further down, it
/// moves the whole screen with it ([BuyPull]) rather than bounce.
class BuyScroll extends StatefulWidget {
  const BuyScroll({super.key, required this.pull, required this.child});

  final BuyPull pull;
  final Widget child;

  @override
  State<BuyScroll> createState() => _BuyScrollState();
}

class _BuyScrollState extends State<BuyScroll> {
  late final _PullController _controller = _PullController(widget.pull);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _controller,
    physics: const AlwaysScrollableScrollPhysics(
      parent: ClampingScrollPhysics(),
    ),
    child: widget.child,
  );
}

class _PullController extends ScrollController {
  _PullController(this.pull);

  final BuyPull pull;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _PullPosition(
    pull: pull,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _PullPosition extends ScrollPositionWithSingleContext {
  _PullPosition({
    required this.pull,
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  final BuyPull pull;

  @override
  void applyUserOffset(double delta) {
    final left = pull.take(delta, atTop: pixels <= minScrollExtent);
    if (left != 0) super.applyUserOffset(left);
  }

  @override
  void goBallistic(double velocity) {
    if (pull.down == 0) return super.goBallistic(velocity);
    // A scroll's speed counts up the page; a pull's, down it.
    pull.letGo(-velocity);
    super.goBallistic(0);
  }
}
