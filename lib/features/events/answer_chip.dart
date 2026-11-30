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
/// (MvpHome; Chip README, "your own Going adds a check"). It reports, and
/// on the Events tab isn't tapped: the whole card opens the event (Sprint
/// 2, decision 7). On Home your answer's chip opens the choices again
/// ([onTap], set 2's build notes).
class AnswerChip extends StatelessWidget {
  const AnswerChip({
    super.key,
    required this.answer,
    this.compact = true,
    this.onTap,
    this.landing,
    this.easesTone = false,
  });

  /// Your answer, or null when you haven't answered.
  final RsvpResponse? answer;
  final bool compact;
  final VoidCallback? onTap;

  /// Home's chip landing and recolouring (`AppChip.landing`,
  /// `AppChip.easesTone`; `HomeAnswerChip`).
  final Animation<double>? landing;
  final bool easesTone;

  /// The chip's word for [answer]: Reply, Going, Maybe or Can't go.
  static String wordFor(AppLocalizations strings, RsvpResponse? answer) =>
      switch (answer) {
        null => strings.eventChipReply,
        RsvpResponse.going => strings.eventChipGoing,
        RsvpResponse.maybe => strings.eventChipMaybe,
        RsvpResponse.no => strings.eventChipCantGo,
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final label = wordFor(strings, answer);
    final tone = switch (answer) {
      null => AppChipTone.needsYou,
      RsvpResponse.going => AppChipTone.positive,
      RsvpResponse.maybe => AppChipTone.pending,
      RsvpResponse.no => AppChipTone.neutral,
    };
    return AppChip(
      label: label,
      tone: tone,
      compact: compact,
      showCheck: !compact && answer == RsvpResponse.going,
      onTap: onTap,
      landing: landing,
      easesTone: easesTone,
    );
  }
}
