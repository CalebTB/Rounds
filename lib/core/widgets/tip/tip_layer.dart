import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import 'tip_bubble.dart';
import 'tip_dim.dart';
import 'tip_place.dart';
import 'tip_step.dart';
import 'tip_words.dart';

/// How a tip comes in where nothing was showing.
enum TipEntrance {
  /// The ring pops onto the control (`duration-base`, `ease-pop`) and the
  /// bubble rises into place (`duration-base`, `ease-settle`).
  pop,

  /// The ring and the bubble fade in (`duration-fast`), as after Settings
  /// has closed.
  fade,
}

/// Moves a [TipLayer] from tip to tip (Tip README, Rules; Motion 48).
/// Each move completes once it has played.
class TipLayerController {
  _TipLayerState? _state;

  _TipLayerState get _layer {
    final state = _state;
    assert(state != null, 'The TipLayer for this controller is not built.');
    return state!;
  }

  /// The tip on show, or null when none is.
  TipStep? get step => _state?._tipStep;

  /// [step] comes in where nothing was showing, by [entrance]. The dim
  /// fades in (`duration-fast`) with them, or, with [dimFirst], before
  /// them, as after the tour's offer has gone (Motion 47).
  Future<void> enter(
    TipStep step, {
    TipEntrance entrance = TipEntrance.pop,
    bool dimFirst = false,
  }) => _layer._enter(step, entrance, dimFirst: dimFirst);

  /// From the tip on show to [step] on the same screen: the clear spot
  /// glides to the new control, changing size on the way (`duration-base`,
  /// `ease-glide`), as the bubble fades out (`duration-fast`), then the
  /// bubble rises in beside it. With Reduce Motion the ring and bubble
  /// fade out and back in place instead.
  Future<void> glide(TipStep step) => _layer._glide(step);

  /// The dim, the spot and the bubble fade out together (`duration-fast`).
  Future<void> leave() => _layer._leave();
}

/// The dim over the whole screen, the tab bar included, with one control
/// left clear and ringed in `coral`, and a bubble beside it saying what it
/// is for (Tip README). Taps on the dim and the clear spot do nothing, and
/// a screen reader hears nothing under it. Driven by its [controller].
class TipLayer extends StatefulWidget {
  const TipLayer({
    super.key,
    required this.controller,
    required this.words,
    required this.onSkip,
    required this.onNext,
  });

  final TipLayerController controller;
  final TipWords words;
  final VoidCallback onSkip;

  /// Next, or Done on the last tip.
  final VoidCallback onNext;

  @override
  State<TipLayer> createState() => _TipLayerState();
}

class _TipLayerState extends State<TipLayer> with TickerProviderStateMixin {
  late final _dim = _controller();
  late final _ring = _controller();
  late final _tip = _controller();
  late final _move = _controller();

  /// Whether the ring and the bubble came in by popping and rising, or by
  /// fading.
  bool _popped = false;

  RRect? _from;
  RRect? _to;
  TipStep? _tipStep;

  AnimationController _controller() =>
      AnimationController(vsync: this, animationBehavior: ReduceMotion.behavior)
        ..addListener(_changed);

  void _changed() => setState(() {});

  bool get _still => ReduceMotion.isOn(context);

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(TipLayer old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller._state = null;
    widget.controller._state = this;
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    for (final c in [_dim, _ring, _tip, _move]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(AnimationController c, double to, Duration length) {
    c.duration = length;
    return c.animateTo(to, duration: length).orCancel.catchError((Object _) {});
  }

  Future<void> _enter(
    TipStep step,
    TipEntrance entrance, {
    bool dimFirst = false,
  }) async {
    final pops = entrance == TipEntrance.pop && !_still;
    final length = pops ? AppDurations.durationBase : AppDurations.durationFast;
    setState(() {
      _from = _to = step.spot;
      _move.value = 1;
      _tipStep = step;
      _popped = pops;
      _ring.value = 0;
      _tip.value = 0;
    });
    final dim = _run(_dim, 1, AppDurations.durationFast);
    if (dimFirst) await dim;
    if (!mounted) return;
    await Future.wait([dim, _run(_ring, 1, length), _run(_tip, 1, length)]);
  }

  Future<void> _glide(TipStep step) async {
    if (_still) {
      _popped = false;
      await Future.wait([
        _run(_ring, 0, AppDurations.durationFast),
        _run(_tip, 0, AppDurations.durationFast),
      ]);
      if (!mounted) return;
      return _enter(step, TipEntrance.fade);
    }
    setState(() {
      _from = _spot;
      _to = step.spot;
      _move.value = 0;
      _popped = false;
    });
    await Future.wait([
      _run(_tip, 0, AppDurations.durationFast),
      _run(_move, 1, AppDurations.durationBase),
    ]);
    if (!mounted) return;
    setState(() {
      _tipStep = step;
      _popped = true;
    });
    await _run(_tip, 1, AppDurations.durationBase);
  }

  Future<void> _leave() {
    _popped = false;
    return Future.wait([
      _run(_dim, 0, AppDurations.durationFast),
      _run(_ring, 0, AppDurations.durationFast),
      _run(_tip, 0, AppDurations.durationFast),
    ]);
  }

  /// The clear spot now, part way through a glide or at rest.
  RRect? get _spot {
    final to = _to;
    if (to == null) return null;
    final t = AppEasing.easeGlide.transform(_move.value);
    return RRect.lerp(_from, to, t);
  }

  /// How far [c] is in, on the curve it came in by.
  double _shown(AnimationController c, Curve popCurve) {
    final curve = _popped && c.status != AnimationStatus.reverse
        ? popCurve
        : AppEasing.easeSettle;
    return curve.transform(c.value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spot = _spot;
    final step = _tipStep;
    final ring = _shown(_ring, AppEasing.easePop);
    final tip = _shown(_tip, AppEasing.easeSettle);
    return LayoutBuilder(
      builder: (context, box) {
        final screen = box.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Takes every tap under the bubble, and hides the screen under
            // it from a screen reader.
            const BlockSemantics(
              child: AbsorbPointer(child: SizedBox.expand()),
            ),
            if (spot != null) ...[
              Opacity(
                opacity: AppEasing.easeSettle.transform(_dim.value),
                child: CustomPaint(
                  painter: TipDimPainter(spot: spot, scrim: c.scrim),
                ),
              ),
              Opacity(
                opacity: ring.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: _popped
                      ? TourAmounts.ringPopFrom +
                            (1 - TourAmounts.ringPopFrom) * ring
                      : 1,
                  origin: spot.center - screen.center(Offset.zero),
                  child: CustomPaint(
                    painter: TipRingPainter(
                      spot: spot,
                      coral: c.coral,
                      coralTint: c.coralTint,
                    ),
                  ),
                ),
              ),
            ],
            if (step != null)
              _placed(step, screen, MediaQuery.paddingOf(context), tip),
          ],
        );
      },
    );
  }

  Widget _placed(TipStep step, Size screen, EdgeInsets safeArea, double tip) {
    final place = TipPlace.of(
      spot: step.spot.outerRect,
      screen: screen,
      safeArea: safeArea,
    );
    final below = place.side == TipSide.below;
    return Positioned.fromRect(
      rect: place.room,
      child: Align(
        alignment: below ? Alignment.topCenter : Alignment.bottomCenter,
        child: IgnorePointer(
          ignoring: _tip.value < 1,
          child: Opacity(
            opacity: tip.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, _popped ? AppSpacing.space2 * (1 - tip) : 0),
              child: TipBubble(
                step: step,
                side: place.side,
                pointerLeft: place.pointerLeft,
                words: widget.words,
                onSkip: widget.onSkip,
                onNext: widget.onNext,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
