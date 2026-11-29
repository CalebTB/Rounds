import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'match_burst.dart';
import 'match_card_controller.dart';
import 'match_faces.dart';
import 'match_flip_box.dart';
import 'revealed_match.dart';

/// Draws your match on the revealed face; [landing] runs as it turns
/// toward you (see `RevealedMatch`).
typedef MatchRevealBuilder =
    Widget Function(BuildContext context, Animation<double> landing);

/// Your Secret Santa match, as a card that is hidden until you tap it
/// (MvpSantaMatch) and shows your match once it is (MvpSantaRevealed),
/// moving as Motion 8 · Secret Santa reveal draws it.
///
/// A tap on the hidden face flips the card over in depth (`easePop`,
/// `durationSlow`), growing to the revealed face's height as it turns. At
/// the halfway point a light haptic lands, dots burst out from the card
/// (`easeSettle`, `durationSlow`) and [revealed]'s landing starts, which
/// pops your match's face in and raises their name. Hide flips it back.
/// Only ever a tap reveals it, in case someone is looking over your
/// shoulder.
///
/// [controller] drives it from the screen: call `reset` whenever you
/// leave the screen, so it is hidden again when you come back. Without
/// one it keeps its own.
///
/// While it is hidden and has never been revealed, with [wiggles], it
/// wiggles to invite a tap every `MatchTiming.wiggleEvery` (Motion 8,
/// `easeGlide`, `durationSlow`); it never settles while it does. With
/// [arrives] it rises in when first built, `space-6` on `easeSettle` in
/// `durationBase`, its dots landing one by one, and gives a success
/// haptic as it lands (Motion 24, "The match card rises, its dots land").
///
/// With Reduce Motion on nothing moves or scales: the faces crossfade in
/// `durationFast`, there is no wiggle and no burst, and it arrives by
/// fading in.
class MatchCard extends StatefulWidget {
  const MatchCard({
    super.key,
    required this.revealed,
    this.controller,
    this.arrives = false,
    this.wiggles = true,
    this.landingLength,
  });

  final MatchRevealBuilder revealed;
  final MatchCardController? controller;
  final bool arrives;
  final bool wiggles;

  /// How long [revealed]'s landing runs: `RevealedMatch.length` unless
  /// told.
  final Duration? landingLength;

  @override
  State<MatchCard> createState() => _MatchCardState();
}

class _MatchCardState extends State<MatchCard> with TickerProviderStateMixin {
  static const _dots = 4;

  MatchCardController? _own;
  MatchCardController get _card =>
      widget.controller ?? (_own ??= MatchCardController());

  late final AnimationController _flip = _run(AppDurations.durationSlow);
  late final AnimationController _land = _run(_landingLength);
  late final AnimationController _burst = _run(AppDurations.durationSlow);
  late final AnimationController _wiggle = _run(MatchTiming.wiggleEvery);
  late final AnimationController _arrive = _run(AppDurations.durationBase);
  late final Listenable _all = Listenable.merge([
    _flip,
    _land,
    _burst,
    _wiggle,
    _arrive,
  ]);

  /// Where the flip runs from and to: 0 hidden, 1 revealed.
  late double _from = _card.revealed ? 1 : 0;
  late double _to = _from;

  /// Whether the revealed face has turned toward you.
  late bool _turned = _card.revealed;

  /// Whether it has been revealed, which ends the wiggle for good.
  late bool _seen = _card.revealed;

  Duration get _landingLength => widget.landingLength ?? RevealedMatch.length;

  bool _still = false;
  bool _started = false;

  AnimationController _run(Duration length) => AnimationController(
    vsync: this,
    duration: length,
    animationBehavior: ReduceMotion.behavior,
  );

  Curve get _flipCurve => _still ? MotionPlan.fade.curve : AppEasing.easePop;

  double get _progress =>
      lerpDouble(_from, _to, _flipCurve.transform(_flip.value))!;

  @override
  void initState() {
    super.initState();
    _flip
      ..value = 1
      ..addListener(_onFlip);
    _land.value = _turned ? 1 : 0;
    _card.addListener(_onCard);
    _arrive.addStatusListener((status) {
      if (status.isCompleted && widget.arrives) {
        unawaited(HapticFeedback.successNotification());
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = ReduceMotion.isOn(context);
    if (!_started) {
      _started = true;
      if (widget.arrives) {
        _arrive
          ..duration = _still ? MotionPlan.fade.duration : _arrive.duration
          ..forward();
      } else {
        _arrive.value = 1;
      }
    }
    _setWiggle();
  }

  @override
  void didUpdateWidget(MatchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = oldWidget.controller ?? _own;
    if (was != _card) {
      was?.removeListener(_onCard);
      _card.addListener(_onCard);
      _onCard();
    }
    _land.duration = _landingLength;
    _setWiggle();
  }

  void _setWiggle() {
    final wiggles = widget.wiggles && !_still && !_seen;
    if (wiggles && !_wiggle.isAnimating) {
      unawaited(_wiggle.repeat());
    } else if (!wiggles && _wiggle.isAnimating) {
      _wiggle
        ..stop()
        ..value = 0;
    }
  }

  void _onCard() {
    final target = _card.revealed ? 1.0 : 0.0;
    if (_card.jumps) {
      _flip.stop();
      _from = _to = target;
      _flip.value = 1;
      _turned = target == 1;
      _land.value = _turned ? 1 : 0;
      _burst.value = 0;
      setState(() {});
      return;
    }
    if (target == _to) return;
    _from = _progress;
    _to = target;
    _flip.duration = _still
        ? MotionPlan.fade.duration
        : AppDurations.durationSlow;
    if (target == 1) {
      _seen = true;
      _setWiggle();
      if (_still && !_turned) {
        // Nothing lands: the face fades in with your match in place.
        _turned = true;
        _land.value = 1;
        unawaited(HapticFeedback.lightImpact());
      }
    }
    _flip.forward(from: 0);
  }

  void _onFlip() {
    final p = _progress;
    if (!_turned && _to == 1 && p >= 0.5) {
      _turned = true;
      unawaited(HapticFeedback.lightImpact());
      _land.forward(from: 0);
      _burst.forward(from: 0);
    } else if (_turned && _to == 0 && (_still ? p <= 0 : p < 0.5)) {
      _turned = false;
      _land.value = 0;
      _burst.value = 0;
    }
  }

  @override
  void dispose() {
    _card.removeListener(_onCard);
    _own?.dispose();
    _flip.dispose();
    _land.dispose();
    _burst.dispose();
    _wiggle.dispose();
    _arrive.dispose();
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

  /// The wiggle's angle, in radians: at rest until the last
  /// `durationSlow` of each round, then through the board's angles.
  double get _wiggleAngle {
    final round = MatchTiming.wiggleEvery.inMicroseconds;
    final from = 1 - AppDurations.durationSlow.inMicroseconds / round;
    final t = _wiggle.value;
    if (t <= from) return 0;
    const turns = [0.0, ...MotionAmounts.matchWiggleDegrees, 0.0];
    final along = (t - from) / (1 - from) * (turns.length - 1);
    final step = math.min(along.floor(), turns.length - 2);
    final eased = AppEasing.easeGlide.transform(along - step);
    final degrees = lerpDouble(turns[step], turns[step + 1], eased)!;
    return degrees * math.pi / 180;
  }

  /// How far the [i]th dot has landed.
  double _dotIn(int i) {
    if (_still || !widget.arrives) return 1;
    return _part(
      _arrive,
      AppDurations.durationStagger * (i + 1),
      AppDurations.durationFast,
      AppEasing.easeSettle,
    );
  }

  Widget _face({
    required Widget child,
    required double opacity,
    required double angle,
    required bool live,
  }) {
    return Visibility(
      visible: opacity > 0,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: IgnorePointer(
        ignoring: !live,
        child: ExcludeSemantics(
          excluding: !live,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 1 / MotionAmounts.matchFlipDepth)
                ..rotateY(angle),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _all,
      builder: (context, _) {
        final p = _progress;
        final showsMatch = _still ? _to == 1 : p >= 0.5;
        final hidden = MatchHiddenFace(
          dotsIn: [for (var i = 0; i < _dots; i++) _dotIn(i)],
          onTap: _card.reveal,
        );
        final revealed = MatchRevealedFace(
          content: widget.revealed(context, _land),
          onHide: _card.hide,
        );
        final Widget card = Stack(
          clipBehavior: Clip.none,
          children: [
            MatchFlipBox(
              turned: p,
              hidden: _face(
                child: hidden,
                opacity: _still ? 1 - p : (p < 0.5 ? 1 : 0),
                angle: _still ? 0 : p * math.pi,
                live: !showsMatch,
              ),
              revealed: _face(
                child: revealed,
                opacity: _still ? p : (p >= 0.5 ? 1 : 0),
                angle: _still ? 0 : p * math.pi - math.pi,
                live: showsMatch,
              ),
            ),
            Positioned.fill(child: MatchBurst(run: _burst.value)),
          ],
        );
        final lift = _still
            ? 1.0
            : _part(
                _arrive,
                Duration.zero,
                AppDurations.durationBase,
                AppEasing.easeSettle,
              );
        final shown = _still
            ? MotionPlan.fade.curve.transform(_arrive.value)
            : lift;
        return Opacity(
          opacity: shown.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, AppSpacing.space6 * (1 - lift)),
            child: Transform.rotate(angle: _wiggleAngle, child: card),
          ),
        );
      },
    );
  }
}
