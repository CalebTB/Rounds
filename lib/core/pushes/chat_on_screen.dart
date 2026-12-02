import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'push_kind.dart';
import 'push_target.dart';

/// Which event's chat the screen shows now, if any, so the in-app banner
/// leaves out a chat push about it: a message for the chat being read
/// just arrives in the thread (Sprint 9's phone finding 2).
///
/// A plain holder, read when a push lands, never watched: setting it
/// rebuilds nothing.
class ChatOnScreen {
  String? _eventId;

  /// The event whose chat shows, or null.
  String? get eventId => _eventId;

  /// The chat for [eventId] came on screen.
  void shows(String eventId) => _eventId = eventId;

  /// The chat for [eventId] left the screen. Another chat that came on
  /// screen meanwhile stays.
  void leaves(String eventId) {
    if (_eventId == eventId) _eventId = null;
  }

  /// Whether [target] is a chat message for the chat on screen.
  bool shown(PushTarget target) =>
      target.kind == PushKind.chatMessage &&
      target.eventId != null &&
      target.eventId == _eventId;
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
