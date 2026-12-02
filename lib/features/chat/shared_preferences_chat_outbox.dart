import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'chat_outbox.dart';

/// [ChatOutbox] in `shared_preferences` (Caleb, Dec 2): iPhone's user
/// defaults, Android's shared preferences, as one JSON list under one
/// key. Waiting messages are few and short, so the whole list is read and
/// written each time. A reinstall clears it.
class SharedPreferencesChatOutbox implements ChatOutbox {
  const SharedPreferencesChatOutbox();

  /// The one key, under the app's own preferences.
  static const outboxKey = 'chat_outbox';

  @override
  Future<List<ChatOutboxEntry>> all() async =>
      _read(await SharedPreferences.getInstance());

  @override
  Future<void> put(ChatOutboxEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = _read(prefs);
    final at = entries.indexWhere((kept) => kept.clientId == entry.clientId);
    if (at < 0) {
      entries.add(entry);
    } else {
      entries[at] = entry;
    }
    await _write(prefs, entries);
  }

  @override
  Future<void> remove(String clientId) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = _read(prefs);
    final before = entries.length;
    entries.removeWhere((kept) => kept.clientId == clientId);
    if (entries.length != before) await _write(prefs, entries);
  }

  /// The kept entries, oldest first. An entry that can't be read is left
  /// out, and a list that can't be read at all is empty.
  static List<ChatOutboxEntry> _read(SharedPreferences prefs) {
    final text = prefs.getString(outboxKey);
    if (text == null) return [];
    try {
      final list = jsonDecode(text) as List<dynamic>;
      final entries = <ChatOutboxEntry>[for (final item in list) ?_entry(item)]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return entries;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  static ChatOutboxEntry? _entry(Object? item) {
    try {
      return ChatOutboxEntry.fromJson(item! as Map<String, dynamic>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Future<void> _write(
    SharedPreferences prefs,
    List<ChatOutboxEntry> entries,
  ) => prefs.setString(
    outboxKey,
    jsonEncode([for (final entry in entries) entry.toJson()]),
  );
}
