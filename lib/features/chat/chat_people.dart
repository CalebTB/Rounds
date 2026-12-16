import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../circles/circles_providers.dart';
import '../crew/crew_providers.dart';
import '../events/events_providers.dart';
import '../events/rsvp_response.dart';
import 'chat_room.dart';

/// Someone in a chat, as the @ list shows them (V2ChatMention): their
/// name, their face's colour, and in an event's chat their answer to the
/// event. A crew chat has no event, so no answer line ([inEvent] false).
@immutable
class ChatPerson {
  const ChatPerson({
    required this.id,
    required this.name,
    required this.color,
    this.answer,
    this.inEvent = true,
  });

  final String id;
  final String name;
  final AvatarColor color;

  /// Their answer, or null when they haven't given one.
  final RsvpResponse? answer;

  /// Whether the chat is an event's, whose @ list says each answer.
  final bool inEvent;

  @override
  bool operator ==(Object other) =>
      other is ChatPerson &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      other.answer == answer &&
      other.inEvent == inEvent;

  @override
  int get hashCode => Object.hash(id, name, color, answer, inEvent);
}

/// The people in an event's chat besides the signed-in person, as the @
/// list offers them (chat piece 1, Builds 11): the group's active members,
/// or for an event for a circle its people. Those going come first, then
/// maybe, no answer and can't go, each in the group's order. Empty while
/// the event or the group is being read.
///
/// An event for a circle is seen only by its people: the circle's members
/// as the person's circles have them, or, while those aren't read or the
/// circle is gone from them, everyone who answered, who are sure to be
/// among its people.
///
/// Keyed by the chat's room. A crew chat (Chat piece 2) offers the group's
/// active members, in the group's order, with no answers: it has no event.
final chatPeopleProvider = Provider.autoDispose
    .family<List<ChatPerson>, ChatRoom>(
      (ref, room) => switch (room) {
        EventChatRoom(:final eventId) => _eventPeople(ref, eventId),
        GroupChatRoom(:final groupId) => _crewPeople(ref, groupId),
      },
    );

/// The people in a group's crew chat besides the signed-in person: its
/// active members, as the group has them. Empty while the group is read.
List<ChatPerson> _crewPeople(Ref ref, String groupId) {
  final viewerId = ref.watch(currentPersonProvider)?.id;
  final crew = ref.watch(crewGroupProvider(groupId)).value;
  if (crew == null) return const [];
  return [
    for (final member in crew.members)
      if (member.id != viewerId)
        ChatPerson(
          id: member.id,
          name: member.firstName,
          color: AvatarColor.forPerson(member.id),
          inEvent: false,
        ),
  ];
}

/// The people in the event's chat, as [chatPeopleProvider] offers them.
List<ChatPerson> _eventPeople(Ref ref, String eventId) {
  final viewerId = ref.watch(currentPersonProvider)?.id;
  final detail = ref.watch(eventDetailProvider(eventId)).value;
  final groupId = detail?.event.groupId ?? ref.watch(currentGroupIdProvider);
  if (detail == null || groupId == null) return const [];
  final crew = ref.watch(crewGroupProvider(groupId)).value;
  if (crew == null) return const [];
  Set<String>? only;
  final circleId = detail.event.circleId;
  if (circleId != null) {
    final circles = ref.watch(groupCirclesProvider(groupId)).value;
    only = {...detail.answers.keys};
    for (final circle in circles ?? const []) {
      if (circle.id == circleId) only = {...circle.memberIds};
    }
  }
  final people = [
    for (final member in crew.members)
      if (member.id != viewerId && (only?.contains(member.id) ?? true))
        ChatPerson(
          id: member.id,
          name: member.firstName,
          color: AvatarColor.forPerson(member.id),
          answer: detail.answerOf(member.id),
        ),
  ];
  int rank(RsvpResponse? answer) => switch (answer) {
    RsvpResponse.going => 0,
    RsvpResponse.maybe => 1,
    null => 2,
    RsvpResponse.no => 3,
  };
  return [
    for (var r = 0; r <= 3; r++)
      ...people.where((person) => rank(person.answer) == r),
  ];
}
