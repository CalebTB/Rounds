import 'chat_room.dart';
import 'chat_thread_copy.dart';

/// The chats' last threads, kept on the phone, one for each person and
/// chat, so a chat opened with no connection still shows what it last
/// read. Only this knows where.
///
/// Each read from the server replaces its chat's copy, so a clear, a
/// cancel, a delete, a report or a block on the server shows here too the
/// next time the chat reads online. The chat opens from a copy only when
/// it can't read the server.
abstract interface class ChatThreadCopies {
  /// [personId]'s copy of the room's chat, or null when there is none, or
  /// it can't be read.
  Future<ChatThreadCopy?> read({
    required String personId,
    required ChatRoom room,
  });

  /// Keeps [copy] as [personId]'s copy of the room's chat, in place of
  /// the one before.
  Future<void> keep({
    required String personId,
    required ChatRoom room,
    required ChatThreadCopy copy,
  });

  /// Removes every copy [personId] has on this phone, when they sign out
  /// or delete their account (Settings, Sprint 11).
  Future<void> clear(String personId);

  /// Removes every copy, anyone's, whose chat the server has cleared by
  /// [now] (`ChatThreadCopy.clearsAt` at or before it), and every copy
  /// that doesn't say when (the next read online writes it again). Run
  /// once at start-up, so a cleared chat's messages don't stay on the
  /// phone.
  Future<void> dropCleared(DateTime now);
}
