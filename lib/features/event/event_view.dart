import 'package:flutter/foundation.dart';

import '../crew/crew_group.dart';
import '../events/event.dart';
import '../events/event_detail.dart';
import '../events/rsvp_response.dart';

/// The event page's content, as the signed-in person sees it: the event,
/// its host, and who is coming, with [myAnswer] as their own answer (the
/// one just picked while it saves, or the one saved) and [myGuests] the
/// guests they bring. Going with 2 guests counts as 3 (Sprint 5).
///
/// Only the group's active members count. Someone who left the group
/// keeps their answer on the server, but it isn't counted and their face
/// isn't shown; a host who left isn't named, since their crewmates can no
/// longer read their profile (Sprint 2 audit).
@immutable
class EventView {
  const EventView({
    required this.event,
    required this.hosting,
    required this.host,
    required this.me,
    required this.myAnswer,
    required this.othersGoing,
    required this.maybeCount,
    required this.noReplyCount,
    this.myGuests = 0,
    this.othersGuests = 0,
    this.withGuestsOf,
    this.linkGuests = 0,
  });

  /// [detail] as [personId] sees it, among [crew]'s active members, with
  /// [myAnswer] and [myGuests] in place of what [detail] holds for them.
  factory EventView.of({
    required EventDetail detail,
    required CrewGroup crew,
    required String personId,
    required RsvpResponse? myAnswer,
    int myGuests = 0,
  }) {
    final event = detail.event;
    final answers = <String, RsvpResponse>{
      for (final entry in detail.answers.entries)
        if (entry.key != personId && crew.member(entry.key) != null)
          entry.key: entry.value,
    };
    final me = crew.member(personId);
    final answered = answers.length + (me != null && myAnswer != null ? 1 : 0);
    final going = [
      for (final entry in answers.entries)
        if (entry.value == RsvpResponse.going) crew.member(entry.key)!,
    ];
    return EventView(
      event: event,
      hosting: event.isHostedBy(personId),
      host: crew.member(event.creatorId),
      me: me,
      myAnswer: myAnswer,
      othersGoing: going,
      othersGuests: going.fold(
        0,
        (sum, member) => sum + detail.guestsOf(member.id),
      ),
      myGuests: me != null && myAnswer == RsvpResponse.going ? myGuests : 0,
      maybeCount:
          answers.values
              .where((answer) => answer == RsvpResponse.maybe)
              .length +
          (me != null && myAnswer == RsvpResponse.maybe ? 1 : 0),
      noReplyCount: crew.members.length - answered,
      withGuestsOf: event.guestsOn && event.groupId == crew.id
          ? crew.name
          : null,
    );
  }

  final Event event;

  /// Whether the signed-in person made it: they see More and Edit event
  /// (Sprint 2, decision 11).
  final bool hosting;

  /// Who made it, while they are still in the group; null once they left.
  final CrewMember? host;

  /// The signed-in person among the members.
  final CrewMember? me;

  /// Their answer, or null when they haven't answered.
  final RsvpResponse? myAnswer;

  /// Everyone else going, in the order they last answered, earliest first.
  final List<CrewMember> othersGoing;

  /// The guests the signed-in person brings: 0 unless they're going.
  final int myGuests;

  /// The guests everyone else going brings, together.
  final int othersGuests;

  final int maybeCount;

  /// The members who haven't answered.
  final int noReplyCount;

  /// For the group plus guests (Sprint 17), the group's name, which the
  /// host line names: "Hosted by Jordan · The Usuals + guests"
  /// (V2EventGuests). Null for any other event, and on a one-off.
  final String? withGuestsOf;

  /// On a group event with guests, the people going from its link, their
  /// plus-ones included (Sprint 17): "6 going, 2 of them guests"
  /// (V2EventGuests). They count as guests.
  final int linkGuests;

  /// This view with the guests from the link counted (Sprint 17): [going]
  /// of them going, their plus-ones included, and [maybe] who said Maybe.
  EventView withLinkGuests({required int going, required int maybe}) =>
      EventView(
        event: event,
        hosting: hosting,
        host: host,
        me: me,
        myAnswer: myAnswer,
        othersGoing: othersGoing,
        maybeCount: maybeCount + maybe,
        noReplyCount: noReplyCount,
        myGuests: myGuests,
        othersGuests: othersGuests,
        withGuestsOf: withGuestsOf,
        linkGuests: linkGuests + going,
      );

  /// Whether the signed-in person is going: their face leads Who's coming.
  bool get youreGoing => me != null && myAnswer == RsvpResponse.going;

  /// Everyone's guests, yours included, and anyone going from the link.
  int get guestCount => myGuests + othersGuests + linkGuests;

  /// Everyone going, their guests included.
  int get goingCount => othersGoing.length + (youreGoing ? 1 : 0) + guestCount;

  @override
  bool operator ==(Object other) =>
      other is EventView &&
      other.event == event &&
      other.hosting == hosting &&
      other.host == host &&
      other.me == me &&
      other.myAnswer == myAnswer &&
      listEquals(other.othersGoing, othersGoing) &&
      other.maybeCount == maybeCount &&
      other.noReplyCount == noReplyCount &&
      other.myGuests == myGuests &&
      other.othersGuests == othersGuests &&
      other.withGuestsOf == withGuestsOf &&
      other.linkGuests == linkGuests;

  @override
  int get hashCode => Object.hash(
    event,
    hosting,
    host,
    me,
    myAnswer,
    Object.hashAll(othersGoing),
    maybeCount,
    noReplyCount,
    myGuests,
    othersGuests,
    withGuestsOf,
    linkGuests,
  );
}
