import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'santa_question_controller.dart';

/// Something on the event page under the RSVP that folds away while the
/// RSVP card asks "Join Secret Santa too?" (MvpSantaEventAsk): the Secret
/// Santa card and "Bringing anyone?". Otherwise it shows while [shown].
///
/// When the question opens it folds in the same beat, `durationPress` and
/// `durationFast` after the tap, so what is under it moves once (Motion
/// 35 · Santa ask); when the question folds it comes back `durationFast`
/// later (Motions 36 and 37). Both glide (`easeGlide`). A change of [shown] alone, as "Bringing anyone?" opening on a
/// Going with nothing to ask, plays at once, as Motion 5 has it. With
/// Reduce Motion on, every change is `Unfold`'s fast crossfade.
class SantaQuestionFold extends ConsumerStatefulWidget {
  const SantaQuestionFold({
    super.key,
    required this.eventId,
    required this.child,
    this.shown = true,
  });

  final String eventId;
  final bool shown;
  final Widget child;

  @override
  ConsumerState<SantaQuestionFold> createState() => _SantaQuestionFoldState();
}

class _SantaQuestionFoldState extends ConsumerState<SantaQuestionFold> {
  /// Whether the question was open at the last build, to tell its change
  /// from one of [SantaQuestionFold.shown].
  bool? _wasAsking;

  /// The curve of the last change, kept until the next one so a rebuild in
  /// between doesn't switch it mid-move: `easeGlide` for the question's
  /// turn, `easeSettle` for [SantaQuestionFold.shown]'s (Motion 5).
  Curve _curve = AppEasing.easeSettle;
  bool? _wasShown;

  @override
  Widget build(BuildContext context) {
    final asking = ref.watch(santaQuestionProvider(widget.eventId));
    final turned = _wasAsking != null && _wasAsking != asking;
    _wasAsking = asking;
    if (turned) {
      _curve = AppEasing.easeGlide;
    } else if (_wasShown != null && _wasShown != widget.shown) {
      _curve = AppEasing.easeSettle;
    }
    _wasShown = widget.shown;
    // `Unfold` reads its wait only as it changes, so this build's is the
    // one that counts.
    // It folds as the question opens, `durationPress` and `durationFast`
    // after the tap (Motion 35), and comes back `durationFast` after the
    // question folds (Motions 36 and 37), its height gliding as the
    // question's does.
    final wait = !turned
        ? Duration.zero
        : asking
        ? AppDurations.durationPress + AppDurations.durationFast
        : AppDurations.durationFast;
    return Unfold(
      open: widget.shown && !asking,
      openAfter: wait,
      foldAfter: wait,
      heightCurve: _curve,
      child: widget.child,
    );
  }
}
