import 'package:flutter/animation.dart';

import '../../../core/theme/theme.dart';

/// Where Motion 49 stands after Open it is tapped, step by step
/// (`MotionCardArrives`, `CardArrivesTiming`): each step's progress from 0
/// to 1, already eased, read from one run of [run] milliseconds.
///
/// With Reduce Motion on ([moves] false) the run is the fast crossfade:
/// the window fades out as the card fades in over `duration-fast`, and
/// every other step is already at its end, so nothing wobbles, turns or
/// falls.
class CardArrival {
  CardArrival({required this.noteCount, required this.moves});

  /// How many notes the card has.
  final int noteCount;

  /// False with Reduce Motion on.
  final bool moves;

  /// How long the whole run lasts: until the last note to land in turn
  /// has landed, or the crossfade.
  Duration get run {
    if (!moves) return CardArrivesTiming.fade;
    return _noteAt(_inTurn - 1) + CardArrivesTiming.step;
  }

  int get _inTurn {
    final count = noteCount < 1 ? 1 : noteCount;
    return count < CardArrivesTiming.notesInTurn
        ? count
        : CardArrivesTiming.notesInTurn;
  }

  Duration _noteAt(int index) {
    final turn = index < _inTurn ? index : _inTurn - 1;
    return CardArrivesTiming.notesAt + CardArrivesTiming.noteGap * turn;
  }

  /// [value] of the run, from 0 to 1, as a step that starts [at] and lasts
  /// [length] sees it, eased on [curve].
  double _step(double value, Duration at, Duration length, Curve curve) {
    final whole = run.inMicroseconds;
    final now = value * whole;
    final from = at.inMicroseconds;
    final t = ((now - from) / length.inMicroseconds).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  double _moving(double value, Duration at, Duration length, Curve curve) =>
      moves ? _step(value, at, length, curve) : 1;

  /// The ring spreading from Open it.
  double ring(double value) => _moving(
    value,
    CardArrivesTiming.ringAt,
    CardArrivesTiming.fade,
    AppEasing.easeSettle,
  );

  /// How far the seal has faded.
  double sealGone(double value) => _moving(
    value,
    CardArrivesTiming.sealAt,
    CardArrivesTiming.fade,
    AppEasing.easeSettle,
  );

  /// How far the front flap has turned down flat.
  double flap(double value) => _moving(
    value,
    CardArrivesTiming.flapAt,
    CardArrivesTiming.flapTurn,
    AppEasing.easeGlide,
  );

  /// How far the back flap has turned up behind the card.
  double backFlap(double value) => _moving(
    value,
    CardArrivesTiming.backFlapAt,
    CardArrivesTiming.flapTurn,
    AppEasing.easeSettle,
  );

  /// How far the letter has peeked out.
  double peek(double value) => _moving(
    value,
    CardArrivesTiming.peekAt,
    CardArrivesTiming.step,
    AppEasing.easeSettle,
  );

  /// How much of the window is still seen: 1 until the card comes, then
  /// fading to 0.
  double window(double value) => moves
      ? 1 -
            _step(
              value,
              CardArrivesTiming.cardAt,
              CardArrivesTiming.fade,
              AppEasing.easeSettle,
            )
      : 1 - AppEasing.easeSettle.transform(value);

  /// How far the plum card has come up.
  double card(double value) => moves
      ? _step(
          value,
          CardArrivesTiming.cardAt,
          CardArrivesTiming.step,
          AppEasing.easeSettle,
        )
      : AppEasing.easeSettle.transform(value);

  /// How far the confetti has fallen in.
  double confetti(double value) => _moving(
    value,
    CardArrivesTiming.confettiAt,
    CardArrivesTiming.confettiRun,
    AppEasing.easeSettle,
  );

  /// How far the greeting has risen.
  double greeting(double value) => _moving(
    value,
    CardArrivesTiming.confettiAt,
    CardArrivesTiming.step,
    AppEasing.easeSettle,
  );

  /// How far the notes sheet has slid up.
  double sheet(double value) => _moving(
    value,
    CardArrivesTiming.sheetAt,
    CardArrivesTiming.step,
    AppEasing.easeSettle,
  );

  /// How far the note at [index], oldest first, has landed.
  double note(double value, int index) => _moving(
    value,
    _noteAt(index),
    CardArrivesTiming.step,
    AppEasing.easeSettle,
  );
}
