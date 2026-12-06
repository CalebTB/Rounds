import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'chat_thread_copies.dart';
import 'chat_thread_copy.dart';

/// [ChatThreadCopies] in `shared_preferences`, as `ChatOutbox` keeps the
/// waiting messages: one JSON value per person and event, under
/// `chat_copy:<person id>:<event id>`. A reinstall clears them.
class SharedPreferencesChatThreadCopies implements ChatThreadCopies {
  const SharedPreferencesChatThreadCopies();

  /// The key of [personId]'s copy of the event's chat.
  static String keyFor({required String personId, required String eventId}) =>
      '$_prefix$personId:$eventId';

  static const _prefix = 'chat_copy:';

  @override
  Future<ChatThreadCopy?> read({
    required String personId,
    required String eventId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(keyFor(personId: personId, eventId: eventId));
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
    required String eventId,
    required ChatThreadCopy copy,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      keyFor(personId: personId, eventId: eventId),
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
