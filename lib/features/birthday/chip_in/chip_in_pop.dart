import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../card/card_confetti.dart';
import 'chip_in_motion.dart';

/// The chip-in's amount line over its bar, with the pop it plays when the
/// chip-in reaches its target (Caleb, Dec 18: the bar fills to the end,
/// then "a little celebration pop").
///
/// Once the bar has grown to full (Motion 33: [chipInFillsAfter], then
/// `durationBase`), over `durationSlow` the bar swells to
/// [BirthdayPlanAmounts.chipInPopSwell] on `easePop` and settles back on
/// `easeSettle`, the phone gives a tap, and the card's confetti bursts up
/// out of the bar on `easeSettle`, behind the words, and fades. The words
/// never change size.
///
/// It plays only when the chip-in goes from short to reached while it is
/// on screen, never the first time it shows. With Reduce Motion on there
/// is no pop: the crossfade around it says it.
class ChipInPop extends StatefulWidget {
  const ChipInPop({
    super.key,
    required this.reached,
    required this.words,
    required this.bar,
  });

  /// Whether the chip-in has reached its target.
  final bool reached;
  final Widget words;
  final Widget bar;

  @override
  State<ChipInPop> createState() => _ChipInPopState();
}

class _ChipInPopState extends State<ChipInPop>
    with SingleTickerProviderStateMixin {
  /// When the pop starts: once the bar has grown to full.
  static final Duration _after = chipInFillsAfter + AppDurations.durationBase;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: _after + AppDurations.durationSlow,
  )..value = 1;

  bool _popping = false;
  Timer? _tap;

  @override
  void didUpdateWidget(ChipInPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reached || !widget.reached) return;
    if (ReduceMotion.isOn(context)) return;
    _popping = true;
    _tap?.cancel();
    _tap = Timer(_after, () => unawaited(HapticFeedback.mediumImpact()));
    _pop.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _popping = false);
    });
  }

  @override
  void dispose() {
    _tap?.cancel();
    _pop.dispose();
    super.dispose();
  }

  /// How far through the pop itself, from 0 to 1.
  double get _p => Interval(
    _after.inMicroseconds / _pop.duration!.inMicroseconds,
    1,
  ).transform(_pop.value);

  double _swell(double p) {
    const top = BirthdayPlanAmounts.chipInSwellShare / 2;
    final up = const Interval(0, top, curve: AppEasing.easePop).transform(p);
    final down = const Interval(
      top,
      BirthdayPlanAmounts.chipInSwellShare,
      curve: AppEasing.easeSettle,
    ).transform(p);
    return 1 + (BirthdayPlanAmounts.chipInPopSwell - 1) * (up - down);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pop,
      builder: (context, _) {
        final p = _p;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (_popping && p > 0) Positioned.fill(child: _Burst(p: p)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                widget.words,
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space2),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(1, _swell(p), 1),
                    child: widget.bar,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The confetti [p] of the way through the pop: each piece rises from the
/// bar to where it lands, turning as it goes, then fades.
class _Burst extends StatelessWidget {
  const _Burst({required this.p});

  final double p;

  @override
  Widget build(BuildContext context) {
    final fly = AppEasing.easeSettle.transform(p);
    final fade = const Interval(
      BirthdayPlanAmounts.chipInFadeFrom,
      1,
    ).transform(p);
    return LayoutBuilder(
      builder: (context, room) {
        final start = room.maxHeight <= 0
            ? 1.0
            : 1 - AppSpacing.space2 / room.maxHeight;
        return Opacity(
          opacity: 1 - fade,
          child: CardConfetti(
            pieces: [
              for (final piece in BirthdayPlanAmounts.chipInBurst)
                ConfettiPiece(
                  piece.left,
                  start + (piece.top - start) * fly,
                  piece.shape,
                  piece.tint,
                  piece.turn * fly,
                ),
            ],
          ),
        );
      },
    );
  }
}
