import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../crew/crew_group.dart';
import '../events/event.dart';
import '../events/event_detail.dart';
import '../events/rsvp_response.dart';

/// One person on the guest list (MvpGuests).
@immutable
class GuestRow {
  const GuestRow({
    required this.member,
    required this.isYou,
    required this.isHost,
    this.guests = 0,
    this.invitedDaysAgo,
    this.guestId,
    this.byLink = false,
  });

  final CrewMember member;

  /// The signed-in person: their row reads "You".
  final bool isYou;

  /// Who made the event: their row reads "Host".
  final bool isHost;

  /// The guests they bring: 0 unless they're going.
  final int guests;

  /// For someone with no reply yet, how many days ago on this phone's
  /// calendar they were invited; null for everyone else.
  final int? invitedDaysAgo;

  /// Their row among the event's guests (Sprint 17), or null for a
  /// member of its group and for a one-off's host: what its host removes.
  final String? guestId;

  /// Whether they answered through the event's link: "Answered by link"
  /// (V2GuestList).
  final bool byLink;

  @override
  bool operator ==(Object other) =>
      other is GuestRow &&
      other.member == member &&
      other.isYou == isYou &&
      other.isHost == isHost &&
      other.guests == guests &&
      other.invitedDaysAgo == invitedDaysAgo &&
      other.guestId == guestId &&
      other.byLink == byLink;

  @override
  int get hashCode => Object.hash(
    member,
    isYou,
    isHost,
    guests,
    invitedDaysAgo,
    guestId,
    byLink,
  );
}

/// Who's coming to an event, as the guest list shows it (MvpGuests;
/// screen build notes, set 3): the group's active members in four parts,
/// in this order, No reply yet, Going, Maybe and Can't go, each with its
/// count. Going's count holds the guests too: going with 2 guests counts
/// as 3 (Sprint 5).
///
/// In each part the host comes first, then you, then everyone else in the
/// order they last answered, earliest first, as Who's coming's faces are;
/// No reply yet's in the order they joined. Someone who left the group
/// keeps their answer on the server but isn't on the list, as on the event
/// page (`EventView`).
///
/// Someone with no reply was invited when the event was made, or when
/// they joined the group, if that was later: they couldn't see it before.
@immutable
class GuestList {
  const GuestList({
    required this.event,
    required this.noReply,
    required this.going,
    required this.maybe,
    required this.cantGo,
    this.linkGuests = const [],
    this.withGuestsOf,
  });

  /// [detail] among [crew]'s active members as [personId] sees it, with
  /// [myAnswer] and [myGuests] in place of what [detail] holds for them
  /// (an answer still saving), and [today] this phone's day, in [zone].
  factory GuestList.of({
    required EventDetail detail,
    required CrewGroup crew,
    required String personId,
    required RsvpResponse? myAnswer,
    required int myGuests,
    required CalendarDay today,
    required PhoneTimeZone zone,
  }) {
    final event = detail.event;
    final answers = <String, RsvpResponse>{
      for (final entry in detail.answers.entries)
        if (entry.key != personId) entry.key: entry.value,
    };
    RsvpResponse? answerOf(String id) =>
        id == personId ? myAnswer : answers[id];
    int guestsOf(String id) => answerOf(id) != RsvpResponse.going
        ? 0
        : id == personId
        ? myGuests
        : detail.guestsOf(id);

    // Answer order, then anyone else in the order they joined: yours sits
    // wherever, since you're put second in each part anyway.
    final ordered = [
      for (final id in answers.keys) ?crew.member(id),
      for (final member in crew.members)
        if (!answers.containsKey(member.id)) member,
    ];
    List<GuestRow> part(RsvpResponse? response) {
      final rows = [
        for (final member in ordered)
          if (answerOf(member.id) == response)
            GuestRow(
              member: member,
              isYou: member.id == personId,
              isHost: event.isHostedBy(member.id),
              guests: guestsOf(member.id),
              invitedDaysAgo: response == null
                  ? _daysSince(event, member, today, zone)
                  : null,
            ),
      ];
      return _hostThenYou(rows);
    }

    return GuestList(
      event: event,
      noReply: part(null),
      going: part(RsvpResponse.going),
      maybe: part(RsvpResponse.maybe),
      cantGo: part(RsvpResponse.no),
    );
  }

  final Event event;
  final List<GuestRow> noReply;
  final List<GuestRow> going;
  final List<GuestRow> maybe;
  final List<GuestRow> cantGo;

  /// On a group event with guests (Sprint 17, V2GuestList), the guests
  /// from its link who are going, apart from the members in [going].
  /// Their Maybe and Can't go are in [maybe] and [cantGo].
  final List<GuestRow> linkGuests;

  /// On a group event with guests, the group's name: Going reads "Going
  /// from The Usuals" and the guests are listed apart. Null otherwise.
  final String? withGuestsOf;

  /// The guests everyone going brings, and on a group event with guests
  /// everyone going from its link too: "2 of them guests".
  int get guestCount =>
      linkGuests.length +
      [...going, ...linkGuests].fold(0, (sum, row) => sum + row.guests);

  /// Everyone going, their guests included.
  int get goingCount => going.length + guestCount;

  static int _daysSince(
    Event event,
    CrewMember member,
    CalendarDay today,
    PhoneTimeZone zone,
  ) {
    final invited = member.joinedAt.isAfter(event.createdAt)
        ? member.joinedAt
        : event.createdAt;
    final days = zone.dayOf(invited).daysUntil(today);
    return days < 0 ? 0 : days;
  }

  /// [rows] with the host first, then you, then the rest in the order
  /// they came in.
  static List<GuestRow> _hostThenYou(List<GuestRow> rows) => [
    ...rows.where((row) => row.isHost),
    ...rows.where((row) => row.isYou && !row.isHost),
    ...rows.where((row) => !row.isYou && !row.isHost),
  ];

  @override
  bool operator ==(Object other) =>
      other is GuestList &&
      other.event == event &&
      listEquals(other.noReply, noReply) &&
      listEquals(other.going, going) &&
      listEquals(other.maybe, maybe) &&
      listEquals(other.cantGo, cantGo) &&
      listEquals(other.linkGuests, linkGuests) &&
      other.withGuestsOf == withGuestsOf;

  @override
  int get hashCode => Object.hash(
    event,
    Object.hashAll(noReply),
    Object.hashAll(going),
    Object.hashAll(maybe),
    Object.hashAll(cantGo),
    Object.hashAll(linkGuests),
    withGuestsOf,
  );
}
