import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'push_kind.dart';
import 'push_target.dart';

/// Which chat the screen shows now, if any, so the in-app banner leaves
/// out a chat push about it: a message for the chat being read just
/// arrives in the thread (Sprint 9's phone finding 2). An event's chat is
/// held by its event's id, a group's crew chat (Chat piece 2) by its
/// group's.
///
/// A plain holder, read when a push lands, never watched: setting it
/// rebuilds nothing.
class ChatOnScreen {
  String? _eventId;
  String? _groupId;

  /// The event whose chat shows, or null.
  String? get eventId => _eventId;

  /// The group whose crew chat shows, or null.
  String? get groupId => _groupId;

  /// The chat for [eventId] came on screen, in place of any other.
  void shows(String eventId) {
    _eventId = eventId;
    _groupId = null;
  }

  /// The chat for [eventId] left the screen. Another chat that came on
  /// screen meanwhile stays.
  void leaves(String eventId) {
    if (_eventId == eventId) _eventId = null;
  }

  /// The crew chat for [groupId] came on screen, in place of any other.
  void showsCrew(String groupId) {
    _groupId = groupId;
    _eventId = null;
  }

  /// The crew chat for [groupId] left the screen. Another chat that came
  /// on screen meanwhile stays.
  void leavesCrew(String groupId) {
    if (_groupId == groupId) _groupId = null;
  }

  /// Whether [target] is a message for the chat on screen: an event's
  /// chat message for its event, or its ask for photos, whose card has
  /// just landed there (photos-2), or a crew chat's message for its group.
  /// A reaction or a mention reads as its chat's message
  /// (`PushTarget.fromData`), so it is left out too.
  bool shown(PushTarget target) => switch (target.kind) {
    PushKind.chatMessage ||
    PushKind.photoAsk => target.eventId != null && target.eventId == _eventId,
    PushKind.crewMessage =>
      target.groupId != null && target.groupId == _groupId,
    _ => false,
  };
}

/// The app's one [ChatOnScreen].
final chatOnScreenProvider = Provider<ChatOnScreen>((ref) => ChatOnScreen());

/// Held by the chat for an event, by its id, while it shows (`WhileShown`):
/// it is the chat on screen until let go, when the chat is covered, the
/// app leaves the front, or the chat closes.
final showingChatProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  final screen = ref.watch(chatOnScreenProvider)..shows(eventId);
  ref.onDispose(() => screen.leaves(eventId));
});

/// Held by a group's crew chat, by the group's id, while it shows, as
/// [showingChatProvider] is by an event's chat.
final showingCrewChatProvider = Provider.autoDispose.family<void, String>((
  ref,
  groupId,
) {
  final screen = ref.watch(chatOnScreenProvider)..showsCrew(groupId);
  ref.onDispose(() => screen.leavesCrew(groupId));
});
