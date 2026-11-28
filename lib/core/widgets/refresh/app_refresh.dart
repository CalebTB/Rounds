import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import '../toast/toast_host.dart';
import '../toast/toast_message.dart';
import 'refresh_mark.dart';

/// Pull down to refresh a scrolling body, on iPhone and Android (Motion 13
/// · Pull to refresh): let go past the edge and the list drops, the two
/// circles come together into the logo above it and breathe, and when
/// [onRefresh] lands the list snaps back with what's new.
///
/// The board drops in 400 ms on Glide and snaps back in 350 ms on Settle;
/// the nearest token for both is `durationBase`. With Reduce Motion on the
/// list stays where it is, all of it still showing (Loading README, "keep
/// the content"), and the loader fades in over its top in `durationFast`,
/// holding still, then fades out when the refresh lands. No board draws
/// this case.
///
/// When [onRefresh] throws, what was on screen stays and a problem toast
/// says so, with Retry (decision 12). The body scrolls even when it is
/// short, so it can always be pulled. The finger's own pull is the phone's:
/// the bounce on iPhone, the stretch on Android.
class AppRefresh extends StatefulWidget {
  const AppRefresh({super.key, required this.onRefresh, required this.child});

  /// Loads the screen again. Throws when it fails.
  final Future<void> Function() onRefresh;

  /// The scrolling body.
  final Widget child;

  @override
  State<AppRefresh> createState() => _AppRefreshState();
}

enum _Phase { idle, dropping, breathing, returning }

class _AppRefreshState extends State<AppRefresh>
    with SingleTickerProviderStateMixin {
  final _indicator = GlobalKey<RefreshIndicatorState>();
  late final AnimationController _drop = AnimationController(vsync: this);

  /// The list's way down on Glide, and back up on Settle.
  late final Animation<double> _fall = CurvedAnimation(
    parent: _drop,
    curve: AppEasing.easeGlide,
    reverseCurve: AppEasing.easeSettle.flipped,
  );

  _Phase _phase = _Phase.idle;

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final still = ReduceMotion.isOn(context);
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final length = still ? MotionPlan.fade.duration : AppDurations.durationBase;
    setState(() => _phase = _Phase.dropping);
    final dropped = _drop.animateTo(1, duration: length).then((_) {
      if (mounted && _phase == _Phase.dropping) {
        setState(() => _phase = _Phase.breathing);
      }
    });
    var failed = false;
    try {
      await Future.wait([widget.onRefresh(), dropped]);
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.returning);
    await _drop.animateBack(0, duration: length);
    if (!mounted) return;
    setState(() => _phase = _Phase.idle);
    if (failed) {
      toasts?.show(
        AppToastMessage.problem(
          strings.refreshFailed,
          onRetry: () => _indicator.currentState?.show(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    final scrolling = ScrollConfiguration.of(context);
    final list = RefreshIndicator.noSpinner(
      key: _indicator,
      onRefresh: _refresh,
      child: ScrollConfiguration(
        behavior: scrolling.copyWith(
          physics: AlwaysScrollableScrollPhysics(
            parent: scrolling.getScrollPhysics(context),
          ),
        ),
        child: widget.child,
      ),
    );
    final Widget? mark = _phase == _Phase.idle
        ? null
        : PositionedDirectional(
            top: AppSpacing.space3,
            start: 0,
            end: 0,
            child: IgnorePointer(
              child: Center(
                child: RefreshMark(
                  gather: _drop,
                  breathing: _phase != _Phase.dropping,
                  still: still,
                ),
              ),
            ),
          );
    if (still) {
      // Nothing moves: the loader shows over the list, which stays put.
      return Stack(children: [list, ?mark]);
    }
    return Stack(
      children: [
        ?mark,
        AnimatedBuilder(
          animation: _drop,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, MotionAmounts.refreshDrop * _fall.value),
            child: child,
          ),
          child: list,
        ),
      ],
    );
  }
}
