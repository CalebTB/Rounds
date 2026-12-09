import '../../l10n/generated/app_localizations.dart';
import 'guest_list.dart';

/// How the guest list words its parts (MvpGuests), from the strings file.
extension GuestWords on AppLocalizations {
  /// The counts under the title: "8 going, 2 of them guests · 1 maybe · 1
  /// no reply", or Who's coming's "8 going · 1 maybe · 1 no reply" while
  /// nobody brings a guest. Going counts the guests.
  ///
  /// A group event with guests says it as V2GuestList does, leaving out
  /// what nobody said: "6 going, 2 of them guests · 1 no reply"
  /// (`guestsOnCounts`).
  String guestCounts(GuestList list) =>
      list.withGuestsOf != null && list.guestCount > 0
      ? guestsOnCounts(
          list.goingCount,
          list.guestCount,
          list.maybe.length,
          list.noReply.length,
        )
      : list.guestCount == 0
      ? eventCounts(list.goingCount, list.maybe.length, list.noReply.length)
      : guestsCountsWithGuests(
          list.goingCount,
          list.guestCount,
          list.maybe.length,
          list.noReply.length,
        );

  /// A row's name: "You" for the signed-in person.
  String guestName(GuestRow row) =>
      row.isYou ? guestsYou : row.member.firstName;

  /// A row's second line, or null with nothing to say: "Host", "+1
  /// guest", "Invited 5 days ago", "Answered by link", or two of them,
  /// "Host · +1 guest".
  /// [readOnly], for a cancelled event, leaves out when they were invited:
  /// there is nothing left to answer.
  String? guestLine(GuestRow row, {required bool readOnly}) {
    final days = row.invitedDaysAgo;
    final parts = [
      if (row.isHost) guestsHost,
      if (row.guests > 0) guestsBringing(row.guests),
      if (days != null && !readOnly) guestsInvited(days),
      if (row.byLink) guestsAnsweredByLink,
    ];
    if (parts.isEmpty) return null;
    return parts.reduce(guestsLineTwo);
  }
}
