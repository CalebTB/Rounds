import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../tour_anchor.dart';
import '../tour_runner.dart';
import '../tour_stop.dart';
import 'tour_spot_control.dart';
import 'tour_spot_corner.dart';
import 'tour_stage.dart';

/// Walks the stops that show, one tip at a time (tour-1, Builds 10, 12, 14
/// and 15). Each stop's tab is switched to as a tap on the tab bar would,
/// its control scrolled into view if it has to be, and its tip shown
/// beside it. A stop whose control isn't on screen when the tour reaches it
/// is skipped and the dots drop by one. Skip, Done and Android's back
/// gesture fade it all out and call [onEnd]; the tour ends where it is.
class TourPlayer extends StatefulWidget {
  const TourPlayer({
    super.key,
    required this.stops,
    required this.anchors,
    required this.stage,
    required this.from,
    required this.ends,
    required this.onEnd,
  });

  /// The stops that show, in order, as counted when the tour started.
  final List<TourStop> stops;
  final TourAnchors anchors;
  final TourStage stage;
  final TourStart from;

  /// Fires when Android's back gesture asks the tour to end.
  final Listenable ends;

  /// Called once everything has faded out.
  final VoidCallback onEnd;

  @override
  State<TourPlayer> createState() => _TourPlayerState();
}

class _TourPlayerState extends State<TourPlayer> {
  final _tip = TipLayerController();
  late final List<TourStop> _stops = [...widget.stops];

  /// The stop on show, from 0, or -1 before the first.
  int _at = -1;
  bool _showing = false;

  /// True while a move plays, when Skip and Next do nothing.
  bool _busy = true;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    widget.ends.addListener(_end);
    WidgetsBinding.instance.addPostFrameCallback((_) => _play(0));
  }

  @override
  void dispose() {
    widget.ends.removeListener(_end);
    super.dispose();
  }

  Future<void> _play(int from) async {
    _busy = true;
    var index = from;
    while (mounted && !_ended && index < _stops.length) {
      final stop = _stops[index];
      final arrived = await _reach(stop);
      if (!mounted || _ended) return;
      if (arrived == null) {
        // Not on screen: skipped, and the dots drop by one.
        setState(() => _stops.removeAt(index));
        continue;
      }
      await _show(index, stop, arrived);
      return;
    }
    if (mounted && !_ended) await _finish();
  }

  /// Brings [stop]'s control onto the screen and says where it is: on its
  /// tab, scrolled into view. Null when it isn't there.
  Future<Rect?> _reach(TourStop stop) async {
    final stage = widget.stage;
    final current = stage.currentTab;
    if (current != null && current != stop.tab) {
      await _hide();
      await stage.openTab(stop.tab);
    }
    if (!mounted) return null;
    final control = widget.anchors.find(stop.anchor);
    if (control == null || !control.mounted) return null;
    if (!_inView(control)) {
      final still = ReduceMotion.isOn(context);
      await _hide();
      if (!control.mounted) return null;
      await Scrollable.ensureVisible(
        control,
        duration: still ? Duration.zero : AppDurations.durationBase,
        curve: AppEasing.easeGlide,
        alignmentPolicy: _below(control)
            ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return null;
    return widget.anchors.placeOf(stop.anchor);
  }

  /// Fades out what is showing, before the screen under it moves.
  Future<void> _hide() async {
    if (!_showing) return;
    _showing = false;
    await _tip.leave();
  }

  Future<void> _show(int index, TourStop stop, Rect control) async {
    final strings = AppLocalizations.of(context);
    final label = strings.tourTipOf(index + 1, _stops.length);
    final step = TipStep(
      control: tourSpotControl(stop.anchor, control),
      corner: tourSpotCorner(stop.anchor),
      title: stop.title(strings),
      line: stop.line(strings),
      index: index,
      count: _stops.length,
      label: label,
    );
    final first = _at < 0;
    final moves = _showing
        ? _tip.glide(step)
        : _tip.enter(
            step,
            entrance: first && widget.from == TourStart.settings
                ? TipEntrance.fade
                : TipEntrance.pop,
            dimFirst: first && widget.from == TourStart.offer,
          );
    _at = index;
    _showing = true;
    _announce('$label. ${step.title}. ${step.line}');
    await moves;
    if (mounted) _busy = false;
  }

  void _announce(String words) => unawaited(
    SemanticsService.sendAnnouncement(
      View.of(context),
      words,
      Directionality.of(context),
    ),
  );

  void _next() {
    if (_busy || _ended) return;
    if (_at >= _stops.length - 1) {
      _end();
      return;
    }
    unawaited(_play(_at + 1));
  }

  void _end() {
    if (_ended) return;
    _busy = true;
    unawaited(_finish());
  }

  Future<void> _finish() async {
    _ended = true;
    if (_showing) await _tip.leave();
    _showing = false;
    if (mounted) widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return TipLayer(
      controller: _tip,
      words: TipWords(
        skip: strings.tourSkip,
        next: strings.tourNext,
        done: strings.tourDone,
      ),
      onSkip: _end,
      onNext: _next,
    );
  }
}

/// Whether [control] is wholly inside the part of its list on show.
bool _inView(BuildContext control) {
  final box = control.findRenderObject();
  final viewport = Scrollable.maybeOf(control)?.context.findRenderObject();
  if (box is! RenderBox || viewport is! RenderBox) return true;
  final place = box.localToGlobal(Offset.zero) & box.size;
  final room = viewport.localToGlobal(Offset.zero) & viewport.size;
  return place.top >= room.top && place.bottom <= room.bottom;
}

/// Whether [control] sits below the part of its list on show.
bool _below(BuildContext control) {
  final box = control.findRenderObject();
  final viewport = Scrollable.maybeOf(control)?.context.findRenderObject();
  if (box is! RenderBox || viewport is! RenderBox) return true;
  final place = box.localToGlobal(Offset.zero) & box.size;
  final room = viewport.localToGlobal(Offset.zero) & viewport.size;
  return place.bottom > room.bottom;
}
