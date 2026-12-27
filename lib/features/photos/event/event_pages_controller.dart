import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_pages_layout.dart';

/// Where an event's two pages stand (Motion 60 · Details and Photos): how
/// far the pages have turned from Details (0) to Photos (1), and how far
/// the heading above the switch has folded away under the bar.
///
/// The pages, the switch's thumb and the bar all read it, so they move as
/// one: under the finger while it drags, then on Settle to the page it
/// ends on. "A quick flick or half way across turns the page. Less, and
/// it goes back." Past either end it gives a little.
///
/// An event with a cover has it over the heading, folding away first
/// (photos-2; V2EventCoverScrolled), and an event with a cover and Details
/// alone stands on that page for good.
///
/// Each page keeps its own place. The heading folds by as much as the page
/// showing has scrolled, up to its own height, and between two pages by a
/// blend of both, so it never jumps as the pages turn.
class EventPagesController extends ChangeNotifier {
  EventPagesController({
    required TickerProvider vsync,
    int startOn = details,
    bool covered = false,
  }) : _covered = covered,
       page = ValueNotifier(startOn),
       _turn = AnimationController.unbounded(
         vsync: vsync,
         value: startOn.toDouble(),
         // Timed at its full length with the phone's own Reduce Motion on.
         animationBehavior: ReduceMotion.behavior,
       ),
       _cover = AnimationController(
         vsync: vsync,
         value: covered ? 1 : 0,
         duration: AppDurations.durationBase,
         animationBehavior: ReduceMotion.behavior,
       ) {
    _turn.addListener(_tell);
    _cover.addListener(_tell);
    topRoom.addListener(_tell);
  }

  /// The two pages, in the order the switch has them.
  static const int details = 0;
  static const int photos = 1;

  final AnimationController _turn;

  /// The cover coming and going, from none (0) to all of it (1).
  final AnimationController _cover;
  bool _covered;
  bool _coverStill = false;
  double _coverRoom = 0;
  double _coverNeeds = 0;
  double _bar = 0;
  final _scrolled = [0.0, 0.0];
  double _heading = 0;
  double _pageHeight = 0;
  double _dragged = 0;
  bool _dragging = false;
  bool _tellAfterFrame = false;
  bool _gone = false;

  /// How much room the heading and the switch take, for the pages'
  /// scrolls to leave at their top (`EventPagesLayout`).
  final EventPagesTopRoom topRoom = EventPagesTopRoom();

  /// The page showing, or the one the pages are turning to.
  final ValueNotifier<int> page;

  /// Whether the heading has folded far enough for the bar to carry the
  /// event's name (Motion 60).
  final ValueNotifier<bool> folded = ValueNotifier(false);

  /// Whether the event has a cover over its pages, or one is on its way in.
  bool get covered => _covered;

  /// How much of the room the cover asks for it has now, from 0 to 1: it
  /// opens and folds on Settle (Motion 59), and with Reduce Motion on is
  /// there at once.
  double get coverOpen => _coverStill
      ? (_cover.value > 0 ? 1 : 0)
      : AppEasing.easeSettle.transform(_cover.value);

  /// How much of the cover's picture shows: it fades in `durationFast`.
  double get coverShown => _coverStill
      ? _cover.value
      : (_cover.value *
                AppDurations.durationBase.inMicroseconds /
                AppDurations.durationFast.inMicroseconds)
            .clamp(0.0, 1.0);

  /// Opens the room for a cover, or folds it away, when [covered] is new.
  /// With [atOnce] all of it is there, for a photo on its way to it from
  /// full screen.
  void coverIs({
    required bool covered,
    required bool still,
    bool atOnce = false,
  }) {
    if (covered == _covered) return;
    _covered = covered;
    _coverStill = still;
    if (atOnce) {
      _cover.value = covered ? 1 : 0;
      return;
    }
    unawaited(
      _cover.animateTo(
        covered ? 1 : 0,
        duration: still ? MotionPlan.fade.duration : AppDurations.durationBase,
      ),
    );
  }

  /// How much of the heading's height is the cover's room, told as it is
  /// built.
  void coverRoomIs(double height) => _coverRoom = height;

  /// How tall what the cover has to say is, under the bar, told as it is
  /// laid out: 0 while it says nothing.
  void coverNeedsIs(double height) {
    if (height == _coverNeeds) return;
    _coverNeeds = height;
    _tell();
  }

  /// How tall the cover is with all its room: as tall as [drawn], or as its
  /// words need at large text, so none of them is cut or goes under the bar.
  double coverHeight(double drawn) =>
      _coverNeeds == 0 ? drawn : math.max(drawn, _bar + _coverNeeds);

  /// The top bar's height, told as it is laid out: it lies over the pages'
  /// top while the event has a cover.
  void barIs(double height) {
    if (height == _bar) return;
    _bar = height;
    _tell();
  }

  /// How much of the pages' top the bar lies over.
  double get _under => _bar * coverOpen;

  /// How far the pages have turned: 0 on Details, 1 on Photos, and a
  /// little past either while a drag pulls at an end.
  double get at => _turn.value;

  /// [at] kept between the two pages.
  double get share => at.clamp(0.0, 1.0);

  /// Whether the switch stays under the bar once the heading has folded
  /// away. At the largest text on a small phone it would cover too much of
  /// the page, so there it goes with the heading, and comes back with it.
  bool get _switchStays =>
      topRoom.height > _heading &&
      topRoom.height - _heading <=
          _pageHeight * EventPagesAmounts.switchStaysUnder;

  /// The furthest the top folds: all of the heading but the gap the
  /// switch keeps under the bar, or the switch too where it doesn't stay.
  /// The cover, which runs up under the bar, folds away with it.
  double get _foldMost => math.max(
    0,
    (_switchStays ? _heading - EventPagesAmounts.pinnedGap : topRoom.height) -
        _under,
  );

  /// A page pulled down past its top takes the heading and the switch
  /// down with it, as the phone's own pages do.
  double _foldOf(int page) => math.min(_scrolled[page], _foldMost);

  /// Whether the pages are between the two, turning or held by a finger:
  /// then the heading is drawn once, over them, and stays still.
  bool get turning => at != details && at != photos;

  /// How far up the heading and the switch have moved.
  double get fold => lerpDouble(_foldOf(details), _foldOf(photos), share)!;

  /// [fold] as a share of all the way.
  double get foldShare =>
      _foldMost <= 0 ? 0 : (fold / _foldMost).clamp(0.0, 1.0);

  /// How far the cover folds before its bottom edge meets the bar.
  double get _coverFolds => math.max(0, _coverRoom - _under);

  /// How far the heading under the cover has folded, as a share of its own
  /// way: without a cover that is [foldShare].
  double get headingShare {
    final way = _foldMost - _coverFolds;
    return way <= 0 ? 0 : ((fold - _coverFolds) / way).clamp(0.0, 1.0);
  }

  /// How far down [page] is moved so its top stays under the switch while
  /// the pages turn between two that have scrolled differently.
  double shiftOf(int page) => _foldOf(page) - fold;

  /// The heading's height, told as it is laid out.
  void headingIs(double height) {
    if (height == _heading) return;
    _heading = height;
    _tell();
  }

  /// The height the pages have, told as they are laid out.
  void pageHeightIs(double height) {
    if (height == _pageHeight) return;
    _pageHeight = height;
    _tell();
  }

  /// How far [page] has scrolled.
  void scrolledTo(int page, double pixels) {
    if (pixels == _scrolled[page]) return;
    _scrolled[page] = pixels;
    _tell();
  }

  /// A finger starts dragging the pages sideways.
  void dragStart() {
    _turn.stop();
    _dragged = share;
    _dragging = true;
  }

  /// The finger moved by [turned], a share of the pages' width, towards
  /// Photos when positive. With [still], Reduce Motion's, nothing follows
  /// it: the page changes when it lets go.
  void dragBy(double turned, {required bool still}) {
    if (!_dragging) return;
    _dragged += turned;
    if (still) return;
    final past = _dragged < 0
        ? _dragged
        : _dragged > 1
        ? _dragged - 1
        : 0.0;
    _turn.value = _dragged.clamp(0.0, 1.0) + past * EventPagesAmounts.endGive;
  }

  /// The finger let go at [speed], in widths a second, towards Photos when
  /// positive. A touch that never became a sideways drag, as one that
  /// scrolled the page instead, ends nothing.
  void dragEnd(double speed, {required bool still}) {
    if (!_dragging) return;
    _dragging = false;
    final int to;
    if (speed.abs() >= GestureAmounts.backFlingWidthsPerSecond) {
      to = speed > 0 ? photos : details;
    } else if (still) {
      final moved = _dragged - page.value;
      to = moved.abs() >= GestureAmounts.backPastShare
          ? (moved > 0 ? photos : details)
          : page.value;
    } else {
      to = _dragged >= GestureAmounts.backPastShare ? photos : details;
    }
    turnTo(to, still: still);
  }

  /// Turns to [to], with a light tap when the page changes. With [still],
  /// in the time of the fast crossfade, which the pages draw as one.
  void turnTo(int to, {required bool still}) {
    if (to != page.value) {
      page.value = to;
      unawaited(HapticFeedback.lightImpact());
    }
    final plan = still
        ? MotionPlan.fade
        : const MotionPlan(
            duration: AppDurations.durationBase,
            curve: AppEasing.easeSettle,
          );
    unawaited(
      _turn.animateTo(
        to.toDouble(),
        duration: plan.duration,
        curve: plan.curve,
      ),
    );
  }

  /// Tells everything reading it, after the frame when the news came
  /// while one was being laid out.
  void _tell() {
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      return _told();
    }
    if (_tellAfterFrame) return;
    _tellAfterFrame = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _tellAfterFrame = false;
      if (!_gone) _told();
    });
  }

  void _told() {
    topRoom.stays = topRoom.height - _foldMost;
    // Under a cover the bar has no ground of its own: it takes one as soon
    // as the cover has gone by, before the heading would run under it.
    folded.value = headingShare > (_covered ? 0 : EventPagesAmounts.foldedPast);
    notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    _turn.dispose();
    _cover.dispose();
    topRoom.dispose();
    page.dispose();
    folded.dispose();
    super.dispose();
  }
}
