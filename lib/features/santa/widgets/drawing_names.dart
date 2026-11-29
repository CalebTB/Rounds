import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'drawing_ring.dart';

/// How the server's draw came out.
enum DrawOutcome { done, failed }

/// Motion 24 · Drawing names, playing while the server draws.
///
/// The faces of [people], everyone who is in, pop onto a ring one by one
/// (`easePop`, `durationFast`, `durationStagger` apart), with "Drawing
/// names" fading in under them. The ring turns half a turn each beat of
/// the loader (`durationLoader`, on `easeGlide`) for as long as
/// [outcome] is null, and one beat at least.
///
/// Pass the server's answer as [outcome] when it comes; the ring finishes
/// its beat first. Done: every face turns plum one by one, so nothing
/// hints at who got whom, then the ring closes into its middle
/// (`easeGlide`, `durationBase`), and [onSettled] is told. Failed:
/// [onSettled] is told as the beat ends, the faces as they were.
///
/// [onSettled] is called once. The screen then puts the next thing in its
/// place through a fast crossfade (`KeptSwitcher`): the match card rising
/// in after a draw, the setup coming back with a toast after a failure.
/// For another draw, give it a new key.
///
/// With Reduce Motion on nothing moves or scales: the faces fade in where
/// they stand, the ring stands still for its beat, and when names are
/// drawn they fade to plum together, in `durationFast`.
class DrawingNames extends StatefulWidget {
  const DrawingNames({
    super.key,
    required this.people,
    required this.outcome,
    required this.onSettled,
  });

  final List<AvatarPerson> people;
  final DrawOutcome? outcome;
  final ValueChanged<DrawOutcome> onSettled;

  @override
  State<DrawingNames> createState() => _DrawingNamesState();
}

class _DrawingNamesState extends State<DrawingNames>
    with TickerProviderStateMixin {
  static const _fast = AppDurations.durationFast;
  static const _stagger = AppDurations.durationStagger;

  late bool _still;
  late final AnimationController _enter;
  late final AnimationController _beat;
  late final AnimationController _settle;
  late final Listenable _all;

  /// Beats the ring has finished.
  int _beats = 0;
  bool _started = false;
  bool _told = false;

  int get _count => widget.people.length;

  /// The pops end the last face's `durationFast` after it starts.
  Duration get _enterLength =>
      _still ? _fast : _fast * 2 + _stagger * math.max(_count - 1, 0);

  /// The faces turn plum, then, a stagger after the last, the ring closes.
  Duration get _closeFrom => _stagger * _count + _fast;

  Duration get _settleLength =>
      _still ? _fast : _closeFrom + AppDurations.durationBase;

  AnimationController _controller() => AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
  );

  @override
  void initState() {
    super.initState();
    _enter = _controller();
    _beat = _controller()
      ..duration = AppDurations.durationLoader
      ..addStatusListener(_onBeat);
    _settle = _controller()..addStatusListener(_onSettle);
    _all = Listenable.merge([_enter, _beat, _settle]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _still = ReduceMotion.isOn(context);
    _enter
      ..duration = _enterLength
      ..forward();
    _settle.duration = _settleLength;
    _beat.forward();
  }

  void _onBeat(AnimationStatus status) {
    if (!status.isCompleted) return;
    switch (widget.outcome) {
      case null:
        _beats++;
        _beat.forward(from: 0);
      case DrawOutcome.done:
        _settle.forward();
      case DrawOutcome.failed:
        _tell(DrawOutcome.failed);
    }
  }

  void _onSettle(AnimationStatus status) {
    if (status.isCompleted) _tell(DrawOutcome.done);
  }

  void _tell(DrawOutcome outcome) {
    if (_told) return;
    _told = true;
    widget.onSettled(outcome);
  }

  @override
  void dispose() {
    _enter.dispose();
    _beat.dispose();
    _settle.dispose();
    super.dispose();
  }

  /// How far [run] is through the part of it from [from] for [length], on
  /// [curve].
  double _part(
    AnimationController run,
    Duration from,
    Duration length,
    Curve curve,
  ) {
    final at = run.value * run.duration!.inMicroseconds;
    final t = (at - from.inMicroseconds) / length.inMicroseconds;
    return curve.transform(t.clamp(0.0, 1.0));
  }

  RingFace _lookOf(int i) {
    if (_still) {
      final shown = MotionPlan.fade.curve.transform(_enter.value);
      final plum = MotionPlan.fade.curve.transform(_settle.value);
      return (scale: 1, shown: shown, plum: plum);
    }
    final pop = _part(_enter, _fast + _stagger * i, _fast, AppEasing.easePop);
    final plum = _part(_settle, _stagger * i, _fast, AppEasing.easeSettle);
    return (scale: pop, shown: pop, plum: plum);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space2),
        child: AnimatedBuilder(
          animation: _all,
          builder: (context, _) {
            final beats = _still
                ? 0.0
                : _beats + AppEasing.easeGlide.transform(_beat.value);
            final open = _still
                ? 1.0
                : 1 -
                      _part(
                        _settle,
                        _closeFrom,
                        AppDurations.durationBase,
                        AppEasing.easeGlide,
                      );
            final label = _still
                ? MotionPlan.fade.curve.transform(_enter.value)
                : _part(_enter, _fast, _fast, AppEasing.easeSettle);
            return Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space4,
              children: [
                DrawingRing(
                  people: widget.people,
                  looks: [for (var i = 0; i < _count; i++) _lookOf(i)],
                  turn: beats * 2 * math.pi * MotionAmounts.drawRingTurnPerBeat,
                  open: open,
                ),
                Opacity(
                  opacity: label,
                  child: Text(
                    strings.santaDrawingNames,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.callout.copyWith(color: c.textMuted),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
