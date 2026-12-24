import 'claim/guest_link.dart';
import 'event_person.dart';
import 'one_off.dart';

/// The signed-in person's one-offs and the people on an event (Sprint 17).
/// Only this knows the server functions behind them.
///
/// Every method throws a `OneOffsFailure`.
abstract interface class OneOffsRepository {
  /// The one-offs in their selector, by title (`my_one_offs()`): those they
  /// host and haven't left, and the events they are a claimed guest on.
  Future<List<OneOff>> myOneOffs();

  /// The event's live link code, made now when it has none
  /// (`event_link`). Host only: notHost, guestsOff.
  Future<String> eventLink(String eventId);

  /// Ends the event's live link and returns a new code
  /// (`replace_event_link`). Host only: notHost, guestsOff.
  Future<String> replaceEventLink(String eventId);

  /// Mutes or unmutes the one-off's pushes for them (`set_event_muted`):
  /// notAGuest for a group event they are a member on.
  Future<void> setMuted(String eventId, bool muted);

  /// Leaves the one-off (`leave_event`): a guest at any time, its host
  /// only once it is over (notOver).
  Future<void> leave(String eventId);

  /// Everyone on the event (`event_people`): the host first, then members
  /// who answered, then guests, each by name.
  Future<List<EventPerson>> eventPeople(String eventId);

  /// Takes a guest off the event (`remove_guest`). Host only: notHost,
  /// guestNotFound.
  Future<void> removeGuest(String guestId);

  /// What the guest link with [code] and [token] is for, claiming nothing:
  /// the guest page's own read (the `guest` function). tooManyCodes when
  /// this address has tried too many bad links.
  Future<GuestLink> guestLink({required String code, required String token});

  /// Makes the guest row the browser kept for link [code] and [token] the
  /// signed-in person's (`claim_guest`), and returns the event's id. Sent
  /// again it changes nothing. guestNotFound for a bad code or token.
  Future<String> claimGuest({required String code, required String token});

  /// The event whose live link has [code], when the signed-in person may
  /// read the link (its host), or null.
  Future<String?> eventOfLink(String code);

  /// Makes every web answer proven with the signed-in account's own
  /// confirmed email theirs (`claim_web_answers`, Sprint 18), and returns
  /// the events' ids, once each; empty for none. Run after every sign-in:
  /// sent again it claims nothing new. noProfile before Your profile.
  Future<List<String>> claimWebAnswers();

  /// Emails a 6-digit code to [email] for "Answered an invite on the
  /// web?" (the `guest` function's `account_code`, Sprint 18). refused for
  /// an address that can't be one, tooManyCodes past the limits.
  Future<void> sendWebAnswersCode(String email);

  /// With the [code] sent to [email], makes every web answer proven with
  /// that email the signed-in person's (`claim_web_answers_with_code`),
  /// and returns the events' ids, once each; empty when the email has
  /// none. wrongCode for a wrong, expired or used code, alike.
  Future<List<String>> claimWebAnswersWithCode({
    required String email,
    required String code,
  });

  /// Make it a round (`make_round`): a group named [groupName] from the
  /// finished one-off, with everyone who came, and returns the group's
  /// id. notHost, notAOneOff, notOver, cancelled, refused (the name).
  Future<String> makeRound({
    required String eventId,
    required String groupName,
  });
}
