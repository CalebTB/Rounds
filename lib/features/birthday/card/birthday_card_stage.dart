import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../birthday_models.dart';
import 'birthday_card_page.dart';
import 'card_arrival.dart';
import 'envelope_window.dart';

/// What the card's window holds, from the envelope to the card (Motion 49
/// · The card arrives and opens): the envelope (`EnvelopeWindow`), which
/// wobbles once a beat after the window has risen; then, from Open it, the
/// flap lifting and the letter peeking out, the window fading as the plum
/// card (`BirthdayCardPage`) comes up with its greeting and confetti, its
/// sheet sliding up and the notes landing one by one.
///
/// Open it calls [onOpened] at once. Later, the card's X and Android's
/// back gesture close the window; Say thanks closes it with true, for the
/// opener to open the crew chat. Leaving, the card fades with the blur
/// over `duration-fast`.
///
/// With Reduce Motion on nothing wobbles, turns or falls: Open it
/// crossfades the window into the card over `duration-fast`.
class BirthdayCardStage extends StatefulWidget {
  const BirthdayCardStage({
    super.key,
    required this.card,
    required this.personName,
    required this.thanks,
    required this.onOpened,
    this.place,
  });

  final BirthdayCard card;
  final String? personName;

  /// Whether the card ends with Say thanks: a card that came today.
  final bool thanks;
  final VoidCallback onOpened;

  /// Which of today's envelopes this is, when there are two or more.
  final ({int at, int of})? place;

  @override
  State<BirthdayCardStage> createState() => _BirthdayCardStageState();
}

class _BirthdayCardStageState extends State<BirthdayCardStage>
    with TickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: CardArrivesTiming.wobbleAfter + CardArrivesTiming.step,
    animationBehavior: ReduceMotion.behavior,
  );

  late final AnimationController _open = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
  );

  late CardArrival _arrival;
  bool _opening = false;

  static final _wobbleTurn = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: -1,
      ).chain(CurveTween(curve: AppEasing.easeGlide)),
      weight: BirthdayAmounts.wobbleBackAt,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: -1,
        end: 1,
      ).chain(CurveTween(curve: AppEasing.easeGlide)),
      weight: BirthdayAmounts.wobbleForwardAt - BirthdayAmounts.wobbleBackAt,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 0,
      ).chain(CurveTween(curve: AppEasing.easeGlide)),
      weight: 1 - BirthdayAmounts.wobbleForwardAt,
    ),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opening) return;
    final moves = !ReduceMotion.isOn(context);
    _arrival = CardArrival(noteCount: widget.card.notes.length, moves: moves);
    if (moves && !_wobble.isAnimating && _wobble.value == 0) {
      _wobble.forward();
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    _open.dispose();
    super.dispose();
  }

  /// The wobble's turn now, as a share of `tilt-lg`.
  double get _turn {
    final whole = _wobble.duration!.inMicroseconds;
    final from = CardArrivesTiming.wobbleAfter.inMicroseconds;
    final length = CardArrivesTiming.step.inMicroseconds;
    final t = ((_wobble.value * whole - from) / length).clamp(0.0, 1.0);
    return t == 0 || t == 1 ? 0 : _wobbleTurn.transform(t);
  }

  void _openIt() {
    if (_opening) return;
    _wobble.stop();
    setState(() => _opening = true);
    widget.onOpened();
    _open.duration = _arrival.run;
    _open.forward();
  }

  void _close([bool thanks = false]) {
    final route = ModalRoute.of(context);
    if (route?.isCurrent ?? false) Navigator.of(context).pop(thanks);
  }

  @override
  Widget build(BuildContext context) {
    final run = ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;
    return AnimatedBuilder(
      animation: Listenable.merge([_wobble, _open]),
      builder: (context, _) {
        final at = _open.value;
        final a = _arrival;
        final window = _opening ? a.window(at) : 1.0;
        final card = _opening ? a.card(at) : 0.0;
        // A see-through Material gives every word the theme's text style,
        // whichever screen opened the card.
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (window > 0)
                ExcludeSemantics(
                  excluding: _opening,
                  child: Opacity(
                    opacity: window,
                    child: EnvelopeWindow(
                      card: widget.card,
                      personName: widget.personName,
                      place: widget.place,
                      opening: _opening,
                      onOpen: _openIt,
                      onLater: _close,
                      steps: (
                        wobble: _opening ? 0 : _turn,
                        ring: _opening ? a.ring(at) : 0,
                        sealGone: _opening ? a.sealGone(at) : 0,
                        flap: _opening ? a.flap(at) : 0,
                        backFlap: _opening ? a.backFlap(at) : 0,
                        peek: _opening ? a.peek(at) : 0,
                      ),
                    ),
                  ),
                ),
              if (_opening)
                FadeTransition(
                  opacity: WindowShown(run),
                  child: Opacity(
                    opacity: card,
                    child: Transform.translate(
                      offset: Offset(0, (1 - card) * BirthdayAmounts.cardRise),
                      child: BirthdayCardPage(
                        card: widget.card,
                        personName: widget.personName,
                        onClose: _close,
                        onThanks: widget.thanks ? () => _close(true) : null,
                        steps: (
                          confetti: a.confetti(at),
                          greeting: a.greeting(at),
                          sheet: a.sheet(at),
                          note: (index) => a.note(at, index),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
