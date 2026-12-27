/// A chat opened on an old message (search-1 Part C, Motion 77 · A result
/// opens): a message search found can be years back, so the chat reads
/// the messages around it and shows that stretch of the past, reading on
/// in both directions from there (`ChatThreadController.showAround`).
/// While it does, it is not the chat's newest page: nothing is marked
/// read, and the phone's copy of the newest messages stays as it is.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat_message.dart';
import 'chat_pages.dart';

/// How many messages a chat opened on an old message reads on each side
/// of it: half a page before and half after, the message between them.
const chatAroundEach = 50;

/// The most messages a stretch of the past is read again in one go, after
/// a Delete or a Report in it. A longer one keeps its messages as they
/// show and reads only the reports again.
const chatPastReadAgainMost = 500;

/// What opening a chat on a message came to.
enum ChatFound {
  /// The chat shows the messages around it.
  shown,

  /// The message isn't there anymore: deleted, cleared with its chat, or
  /// from someone the reader has blocked since (V2SearchGone).
  gone,

  /// It couldn't be read: no connection, or the server refused.
  failed,
}

/// [shown], a stretch of the past (oldest first), with [newer] after it:
/// a page read from its last message on, of which only the ones that come
/// after that message are added, so a seam never shows one twice.
List<ChatMessage> appendNewerPage(
  List<ChatMessage> shown,
  List<ChatMessage> newer,
) {
  if (shown.isEmpty) return List.unmodifiable(newer);
  final last = shown.last;
  return List.unmodifiable([
    ...shown,
    for (final message in newer)
      if (compareChatOrder(message, last) > 0) message,
  ]);
}

/// The chats about to open on an old message, each named for just as long
/// as it takes to make its thread: a thread made for one of them reads
/// nothing by itself and marks nothing read, and waits to be told which
/// message to open on (`ChatThreadController.showAround`).
class ChatPastAsks {
  final _rooms = <ChatRoom>{};

  /// Whether [room]'s thread is being made to open on an old message.
  bool has(ChatRoom room) => _rooms.contains(room);

  /// Runs [make], which makes [room]'s thread if it isn't there yet, with
  /// the room named meanwhile.
  T around<T>(ChatRoom room, T Function() make) {
    _rooms.add(room);
    try {
      return make();
    } finally {
      _rooms.remove(room);
    }
  }
}

/// The app's one [ChatPastAsks].
final chatPastAsksProvider = Provider<ChatPastAsks>((ref) => ChatPastAsks());
