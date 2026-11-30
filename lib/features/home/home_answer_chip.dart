import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../events/answer_chip.dart';
import '../events/rsvp_response.dart';

/// The chip on a Home card that can be answered in place (Motion 5 · RSVP
/// pick, "On Home the choices fold, chip lands"): Reply while the event
/// waits on you, then your answer.
///
/// When you first answer, Reply goes and your answer's chip lands: its
/// pill grows from nothing to full on `easePop` in `durationFast` while
/// its words fade in at full size, never scaled (the board's `m-pop`, with
/// text kept its size as Sprint 2 kept Motion 14's). A later change of
/// answer doesn't land again: the same chip recolours over `durationFast`
/// (`AppChip.easesTone`), as the board's `transition: background, color`
/// does. A chip that is there when the card is first built is in place.
///
/// With Reduce Motion on nothing scales: Reply and your answer crossfade,
/// fast, and a change of answer still eases its colours.
class HomeAnswerChip extends StatefulWidget {
  const HomeAnswerChip({
    super.key,
    required this.answer,
    required this.compact,
    this.onTap,
  });

  /// Your answer, or null for Reply.
  final RsvpResponse? answer;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<HomeAnswerChip> createState() => _HomeAnswerChipState();
}

class _HomeAnswerChipState extends State<HomeAnswerChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _land = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  );

  @override
  void didUpdateWidget(HomeAnswerChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final lands = oldWidget.answer == null && widget.answer != null;
    if (lands && !ReduceMotion.isOn(context)) _land.forward(from: 0);
  }

  @override
  void dispose() {
    _land.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final answered = widget.answer != null;
    // Reply and your answer are two chips, so the answer's starts in its
    // own colours; your answer's one chip carries every change after.
    final chip = AnswerChip(
      key: ValueKey(answered),
      answer: widget.answer,
      compact: widget.compact,
      onTap: widget.onTap,
      landing: answered ? _land : null,
      easesTone: true,
    );
    if (!ReduceMotion.isOn(context)) return chip;
    final fade = MotionPlan.fade;
    return KeptSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      switchOutCurve: fade.curve,
      child: chip,
    );
  }
}
