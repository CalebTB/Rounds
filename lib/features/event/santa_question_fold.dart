import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'santa_question_controller.dart';

/// Something on the event page under the RSVP that folds away while the
/// RSVP card asks "Join Secret Santa too?" (MvpSantaEventAsk): the Secret
/// Santa card and "Bringing anyone?". Otherwise it shows while [shown].
///
/// When the question opens it folds in the same beat, `durationFast`
/// after the tap, so what is under it moves once (Motion 35 · Santa ask);
/// when the question folds it comes back `durationFast` later (Motions 36
/// and 37). A change of [shown] alone, as "Bringing anyone?" opening on a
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

  @override
  Widget build(BuildContext context) {
    final asking = ref.watch(santaQuestionProvider(widget.eventId));
    final turned = _wasAsking != null && _wasAsking != asking;
    _wasAsking = asking;
    // `Unfold` reads its wait only as it changes, so this build's is the
    // one that counts.
    final wait = turned ? AppDurations.durationFast : Duration.zero;
    return Unfold(
      open: widget.shown && !asking,
      openAfter: wait,
      foldAfter: wait,
      child: widget.child,
    );
  }
}
