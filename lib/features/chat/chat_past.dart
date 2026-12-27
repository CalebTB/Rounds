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
import 'chat_repository.dart';

/// How many messages a chat opened on an old message reads on each side
/// of it: half a page before and half after, the message between them.
const chatAroundEach = 50;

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

/// Reads one chat's past, a page at a time.
class ChatPastReader {
  const ChatPastReader(this._repository, this._room);

  final ChatRepository _repository;
  final ChatRoom _room;

  /// The messages around [found]: up to [chatAroundEach] either side, and
  /// whether there may be more each way. Null when [found] itself has gone.
  Future<({List<ChatMessage> messages, bool hasOlder, bool hasNewer})?> around(
    ChatMessage found,
  ) async {
    final (older, onward) = await (
      _repository.messages(_room, before: found, limit: chatAroundEach),
      _repository.messagesFrom(_room, found, limit: chatAroundEach + 1),
    ).wait;
    if (onward.firstOrNull?.id != found.id) return null;
    return (
      messages: List<ChatMessage>.unmodifiable([...older, ...onward]),
      hasOlder: older.length == chatAroundEach,
      hasNewer: onward.length > chatAroundEach,
    );
  }

  /// The page from [last] on, itself first while it is there, and whether
  /// there may be more after it.
  Future<({List<ChatMessage> messages, bool hasNewer})> pageAfter(
    ChatMessage last,
  ) async {
    final page = await _repository.messagesFrom(
      _room,
      last,
      limit: chatPageSize + 1,
    );
    return (messages: page, hasNewer: page.length > chatPageSize);
  }

  /// The stretch from [first] to [last] as it is now, and whether there
  /// may be more after it. Either may have gone since.
  Future<({List<ChatMessage> messages, bool hasNewer})> stretch(
    ChatMessage first,
    ChatMessage last,
  ) async {
    var read = await pageAfter(first);
    var messages = read.messages;
    while (read.hasNewer && compareChatOrder(messages.last, last) < 0) {
      read = await pageAfter(messages.last);
      messages = appendNewerPage(messages, read.messages);
    }
    return (messages: messages, hasNewer: read.hasNewer);
  }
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
