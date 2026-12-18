import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat_room.dart';

/// Words handed to a chat's message box from outside the chat, waiting
/// there until the chat opens and takes them, once: Say thanks at the end
/// of a birthday card fills its group's crew chat box with "Thank you,
/// everyone! I loved the card." for the birthday person to send or change
/// (bday-1, Builds 15). Nothing is ever sent by itself.
class ChatDraftOffers {
  final _waiting = <ChatRoom, String>{};

  /// Leaves [words] for [room]'s box, in place of any left before.
  void offer(ChatRoom room, String words) => _waiting[room] = words;

  /// The words left for [room], once; null when there are none.
  String? take(ChatRoom room) => _waiting.remove(room);
}

/// The app's one [ChatDraftOffers].
final chatDraftOffersProvider = Provider<ChatDraftOffers>(
  (ref) => ChatDraftOffers(),
);
