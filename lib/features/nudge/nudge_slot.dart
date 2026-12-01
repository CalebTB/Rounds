import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'nudge_controller.dart';
import 'nudge_failure.dart';
import 'nudge_providers.dart';
import 'nudge_words.dart';

/// The host's Nudge at the end of one person's row (MvpGuests,
/// MvpSantaHost): a tap sends it at once (`NudgeController`), and once it
/// lands, or if they were nudged in the last day, it reads "Nudged"
/// (`NudgeButton`, Motion 12 · Nudge).
///
/// Put it only on the rows of people who haven't answered, for the host,
/// while the event is on. A nudge that doesn't go says so in a toast:
///   * already nudged today: the button shows Nudged, and the toast says
///     so;
///   * nothing to nudge about, as they just answered: the list is read
///     again ([onStale]), and the toast says so;
///   * no connection: the problem toast, whose Retry sends it again;
///   * anything else, the screen is out of date: the problem toast, whose
///     Retry reads it again ([onStale]).
class NudgeSlot extends ConsumerStatefulWidget {
  const NudgeSlot({
    super.key,
    required this.topic,
    required this.personId,
    required this.name,
    required this.onStale,
    this.keepsWidth = true,
  });

  final NudgeTopic topic;
  final String personId;

  /// Their first name, for the toasts and screen readers.
  final String name;

  /// Reads the list the row is on again.
  final VoidCallback onStale;

  /// `NudgeButton.keepsWidth`: false for a row whose words are a sentence.
  final bool keepsWidth;

  @override
  ConsumerState<NudgeSlot> createState() => _NudgeSlotState();
}

class _NudgeSlotState extends ConsumerState<NudgeSlot> {
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final id = widget.personId;
    final recently =
        ref.watch(nudgedRecentlyProvider(widget.topic)).value ?? const {};
    final sends = ref.watch(nudgeSendsProvider(widget.topic));
    final state = sends.sent.contains(id) || recently.contains(id)
        ? NudgeButtonState.nudged
        : sends.sending.contains(id)
        ? NudgeButtonState.sending
        : NudgeButtonState.ready;
    return NudgeButton(
      state: state,
      onPressed: () => unawaited(_send()),
      semanticLabel: strings.nudgeButtonLabel(widget.name),
      nudgedSemanticLabel: strings.nudgeButtonNudgedLabel(widget.name),
      keepsWidth: widget.keepsWidth,
    );
  }

  Future<void> _send() async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final name = widget.name;
    final onStale = widget.onStale;
    final problem = await ref
        .read(nudgeSendsProvider(widget.topic).notifier)
        .send(widget.personId);
    if (problem == null) return;
    final words = strings.nudgeProblemWords(problem, name);
    switch (problem) {
      case NudgeProblem.tooSoon:
        toasts?.show(AppToastMessage.confirm(words));
      case NudgeProblem.nothingToNudge:
        if (mounted) onStale();
        toasts?.show(AppToastMessage.confirm(words));
      case NudgeProblem.unreachable:
        toasts?.show(
          AppToastMessage.problem(
            words,
            onRetry: () {
              if (mounted) unawaited(_send());
            },
          ),
        );
      case NudgeProblem.cancelled ||
          NudgeProblem.alreadyDrawn ||
          NudgeProblem.notFound ||
          NudgeProblem.off ||
          NudgeProblem.refused:
        toasts?.show(
          AppToastMessage.problem(
            words,
            onRetry: () {
              if (mounted) onStale();
            },
          ),
        );
    }
  }
}
