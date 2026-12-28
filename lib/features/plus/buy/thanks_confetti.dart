import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../birthday/card/card_confetti.dart';

/// The confetti over the thank-you's plum (V2PlusThanks). It falls into
/// place on `ease-settle` in `duration-slow`, a sixth of it at a time,
/// `duration-stagger` apart (Motion 67). With Reduce Motion on it is
/// already down.
class ThanksConfetti extends StatefulWidget {
  const ThanksConfetti({super.key});

  @override
  State<ThanksConfetti> createState() => _ThanksConfettiState();
}

class _ThanksConfettiState extends State<ThanksConfetti>
    with SingleTickerProviderStateMixin {
  static const _turns = PlusBuyAmounts.confettiTurns;

  late final AnimationController _fall = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration:
        AppDurations.durationStagger * (_turns - 1) + AppDurations.durationSlow,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (ReduceMotion.isOn(context)) {
      _fall.value = 1;
    } else {
      _fall.forward();
    }
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  /// How far along [length] is, for the pieces that fall in [turn].
  double _at(int turn, Duration length) {
    final run = _fall.duration! * _fall.value;
    final since = run - AppDurations.durationStagger * turn;
    final share = since.inMicroseconds / length.inMicroseconds;
    return AppEasing.easeSettle.transform(share.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _fall,
    builder: (context, _) => Stack(
      fit: StackFit.expand,
      children: [
        for (var turn = 0; turn < _turns; turn++)
          Opacity(
            opacity: _at(turn, AppDurations.durationFast),
            child: Transform.translate(
              offset: Offset(
                0,
                -PlusBuyAmounts.confettiFall *
                    (1 - _at(turn, AppDurations.durationSlow)),
              ),
              child: CardConfetti(
                pieces: [
                  for (
                    var i = turn;
                    i < PlusBuyAmounts.confetti.length;
                    i += _turns
                  )
                    PlusBuyAmounts.confetti[i],
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
