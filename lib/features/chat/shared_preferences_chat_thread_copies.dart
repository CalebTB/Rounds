import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'chat_room.dart';
import 'chat_thread_copies.dart';
import 'chat_thread_copy.dart';

/// [ChatThreadCopies] in `shared_preferences`, as `ChatOutbox` keeps the
/// waiting messages: one JSON value per person and chat, under
/// `chat_copy:<person id>:<event id>` for an event's chat, as before Chat
/// piece 2, and `chat_copy:<person id>:group:<group id>` for a crew chat
/// ([ChatRoom.storageKey]). A reinstall clears them.
class SharedPreferencesChatThreadCopies implements ChatThreadCopies {
  const SharedPreferencesChatThreadCopies();

  /// The key of [personId]'s copy of the room's chat.
  static String keyFor({required String personId, required ChatRoom room}) =>
      '$_prefix$personId:${room.storageKey}';

  static const _prefix = 'chat_copy:';

  @override
  Future<ChatThreadCopy?> read({
    required String personId,
    required ChatRoom room,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(keyFor(personId: personId, room: room));
    if (text == null) return null;
    try {
      return ChatThreadCopy.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> keep({
    required String personId,
    required ChatRoom room,
    required ChatThreadCopy copy,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      keyFor(personId: personId, room: room),
      jsonEncode(copy.toJson()),
    );
  }

  @override
  Future<void> dropCleared(DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      final clearsAt = _clearsAt(prefs.getString(key));
      if (clearsAt == null || !clearsAt.isAfter(now)) await prefs.remove(key);
    }
  }

  /// When the copy written as [text] clears, or null when it doesn't say
  /// or can't be read.
  static DateTime? _clearsAt(String? text) {
    if (text == null) return null;
    try {
      return ChatThreadCopy.fromJson(
        jsonDecode(text) as Map<String, dynamic>,
      ).clearsAt;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> clear(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = '$_prefix$personId:';
    for (final key in prefs.getKeys().where((k) => k.startsWith(prefix))) {
      await prefs.remove(key);
    }
  }
}
