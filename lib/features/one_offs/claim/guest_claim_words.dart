import '../../../l10n/generated/app_localizations.dart';
import '../../events/rsvp_response.dart';
import 'guest_claim_controller.dart';

/// How "You're in" words the answer that came with the guest (V2GuestApp).
extension GuestClaimWords on AppLocalizations {
  /// "Your Going for Maya's housewarming came with you from the web page.",
  /// or, with no answer to bring, that the event is theirs now.
  String guestClaimLine(GuestClaimed claimed) {
    final answer = switch (claimed.answer) {
      RsvpResponse.going => guestClaimGoing,
      RsvpResponse.maybe => guestClaimMaybe,
      RsvpResponse.no => guestClaimCantGo,
      null => null,
    };
    return answer == null
        ? guestClaimNoAnswer(claimed.title)
        : guestClaimAnswer(answer, claimed.title);
  }
}
