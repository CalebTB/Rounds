import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'rsvp_response.dart';

/// The chip on an event card: your answer, or Reply while the event waits
/// on you (Chip README, Status). Going is `mint`, Maybe `sunny`, Can't go
/// `fill`, Reply `coral-tint`.
///
/// [compact] on the Events tab's cards (MvpEvents, no check); the standard
/// size on Home's Up next card, where your own Going adds the check
/// (MvpHome; Chip README, "your own Going adds a check"). It reports and
/// isn't tapped: the whole card opens the event (Sprint 2, decision 7).
class AnswerChip extends StatelessWidget {
  const AnswerChip({super.key, required this.answer, this.compact = true});

  /// Your answer, or null when you haven't answered.
  final RsvpResponse? answer;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final (label, tone) = switch (answer) {
      null => (strings.eventChipReply, AppChipTone.needsYou),
      RsvpResponse.going => (strings.eventChipGoing, AppChipTone.positive),
      RsvpResponse.maybe => (strings.eventChipMaybe, AppChipTone.pending),
      RsvpResponse.no => (strings.eventChipCantGo, AppChipTone.neutral),
    };
    return AppChip(
      label: label,
      tone: tone,
      compact: compact,
      showCheck: !compact && answer == RsvpResponse.going,
    );
  }
}
