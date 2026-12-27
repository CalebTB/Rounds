import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';

/// Takes the album's list to a year (Motion 56, "The list glides to that
/// year"): on `easeGlide` in `durationBase`, the top of the year's heading
/// coming to the top of the list.
///
/// A jump longer than a screen starts a screen away, so only the last
/// screen glides and it "never races past hundreds of photos". The list
/// only builds the events near the screen, so where a far year sits is a
/// guess until the list is there: the glide asks [top] again on every
/// frame and ends where the heading really is.
///
/// With Reduce Motion on nothing glides: the list fades out and in over
/// `durationFast`, already at the year when it comes back ("the list jumps
/// with a crossfade"). Draw the list at [shown] of its opacity.
class AlbumYearGlide {
  AlbumYearGlide({required TickerProvider vsync, required this.scroll})
    : _run = AnimationController(
        vsync: vsync,
        animationBehavior: ReduceMotion.behavior,
      ) {
    _run.addListener(_frame);
  }

  /// The album's list.
  final ScrollController scroll;
  final AnimationController _run;

  double Function()? _top;
  double _from = 0;
  MotionPlan _plan = MotionPlan.fade;
  int _asked = 0;
  bool _going = false;

  /// Fires as [shown] changes.
  Listenable get changes => _run;

  /// Whether the list is on its way to a year.
  bool get running => _going;

  /// How much of the list shows, 0 to 1: all of it, but through the dip of
  /// a Reduce Motion jump.
  double get shown {
    if (!_run.isAnimating || _plan.moves) return 1;
    return _plan.curve.transform((2 * _run.value - 1).abs());
  }

  /// Glides the list until [top] is at its top. [top] is where the year's
  /// heading sits in the list now, within the list's reach, read again as
  /// the list builds its way there.
  Future<void> to(double Function() top, {required MotionPlan plan}) async {
    if (!scroll.hasClients) return;
    final asked = ++_asked;
    _run.stop();
    _going = true;
    _top = top;
    _plan = plan;
    final position = scroll.position;
    if (plan.moves) {
      // Start no more than a screen away. Each hop builds the list where
      // it lands, which can move the heading, so look again a few times.
      for (var hop = 0; hop < _hops; hop++) {
        final screen = position.viewportDimension;
        final away = top() - position.pixels;
        if (away.abs() <= screen) break;
        position.jumpTo(top() - away.sign * screen);
        await WidgetsBinding.instance.endOfFrame;
        if (asked != _asked) return;
        if (!scroll.hasClients) {
          _going = false;
          return;
        }
      }
    }
    _from = position.pixels;
    _run.duration = plan.duration;
    await _run.forward(from: 0).orCancel.catchError((Object _) {});
    if (asked == _asked) _going = false;
  }

  /// Leaves the list where it is, as a finger on it does, and showing in
  /// full: a Reduce Motion jump caught in its dip must not stay dipped.
  void stop() {
    _asked++;
    _going = false;
    if (!_run.isAnimating) return;
    _top = null;
    // Ends the run and tells whoever draws [shown], which stopping alone
    // does not.
    _run.value = _run.upperBound;
  }

  void dispose() {
    _asked++;
    _run.dispose();
  }

  /// The most hops toward a far year before the glide starts.
  static const _hops = 3;

  void _frame() {
    final top = _top;
    if (top == null || !scroll.hasClients) return;
    final position = scroll.position;
    if (_plan.moves) {
      final t = _plan.curve.transform(_run.value);
      position.jumpTo(lerpDouble(_from, top(), t)!);
    } else if (_run.value >= _half) {
      // From the middle of the dip, where the list is unseen, it is at the
      // year, and stays on it as the list builds there.
      position.jumpTo(top());
    }
  }

  /// The middle of the Reduce Motion dip, where the list is unseen.
  static const _half = 0.5;
}
