import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../events/event.dart';
import '../events/event_start.dart';

/// An event `search_group` found by its name or its place.
@immutable
class FoundEvent {
  const FoundEvent({
    required this.id,
    required this.title,
    required this.status,
    this.start,
    this.placeName,
    this.address,
  });

  factory FoundEvent.fromJson(Map<String, dynamic> row) => FoundEvent(
    id: row['id'] as String,
    title: row['title'] as String,
    status: EventStatus.fromWire(row['status'] as String),
    start: _start(row['starts_at'], row['starts_on']),
    placeName: _words(row['place_name']),
    address: _words(row['address']),
  );

  final String id;
  final String title;
  final EventStatus status;

  /// When it starts, or null for a date poll with no day picked yet.
  final EventStart? start;
  final String? placeName;
  final String? address;

  bool get isCancelled => status == EventStatus.cancelled;
}

/// Which chat a found message was written in.
enum FoundChat {
  crew('crew'),
  event('event');

  const FoundChat(this.wireName);

  final String wireName;

  static FoundChat fromWire(String wireName) {
    for (final chat in values) {
      if (chat.wireName == wireName) return chat;
    }
    throw FormatException('Not a chat', wireName);
  }
}

/// A message `search_group` found by its words.
@immutable
class FoundMessage {
  const FoundMessage({
    required this.id,
    required this.chat,
    required this.writerId,
    required this.body,
    required this.writtenAt,
    this.eventId,
    this.eventTitle,
  });

  factory FoundMessage.fromJson(Map<String, dynamic> row) => FoundMessage(
    id: row['id'] as String,
    chat: FoundChat.fromWire(row['chat'] as String),
    writerId: row['user_id'] as String?,
    body: row['body'] as String,
    writtenAt: DateTime.parse(row['created_at'] as String).toUtc(),
    eventId: row['event_id'] as String?,
    eventTitle: _words(row['event_title']),
  );

  final String id;
  final FoundChat chat;

  /// Who wrote it, or null once their account is gone.
  final String? writerId;
  final String body;
  final DateTime writtenAt;

  /// Its event and the event's name, for a message in an event's chat.
  final String? eventId;
  final String? eventTitle;
}

/// A place `search_group` found by its name or address: everywhere the
/// group's events have been, each once.
@immutable
class FoundPlace {
  const FoundPlace({
    required this.eventCount,
    required this.lastEventId,
    this.placeName,
    this.address,
    this.lastStart,
  });

  factory FoundPlace.fromJson(Map<String, dynamic> row) => FoundPlace(
    placeName: _words(row['place_name']),
    address: _words(row['address']),
    eventCount: (row['event_count'] as num).toInt(),
    lastEventId: row['last_event_id'] as String,
    lastStart: _start(row['last_starts_at'], row['last_starts_on']),
  );

  final String? placeName;
  final String? address;

  /// How many of the group's events were here.
  final int eventCount;

  /// The latest of them, and when it starts.
  final String lastEventId;
  final EventStart? lastStart;

  /// What the place is called: its name, or its address when it has none.
  String get title => placeName ?? address ?? '';

  /// The address under [title], or null when the address is the title or
  /// there is none.
  String? get line => placeName == null ? null : address;
}

/// One answer from `search_group`: up to twenty of each kind, the newest
/// first, and whether there were more of each.
@immutable
class SearchResults {
  const SearchResults({
    this.events = const [],
    this.messages = const [],
    this.places = const [],
    this.moreEvents = false,
    this.moreMessages = false,
    this.morePlaces = false,
  });

  factory SearchResults.fromJson(Map<String, dynamic> answer) {
    final more = (answer['more'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SearchResults(
      events: [
        for (final row in _rows(answer['events'])) FoundEvent.fromJson(row),
      ],
      messages: [
        for (final row in _rows(answer['messages'])) FoundMessage.fromJson(row),
      ],
      places: [
        for (final row in _rows(answer['places'])) FoundPlace.fromJson(row),
      ],
      moreEvents: more['events'] == true,
      moreMessages: more['messages'] == true,
      morePlaces: more['places'] == true,
    );
  }

  final List<FoundEvent> events;
  final List<FoundMessage> messages;
  final List<FoundPlace> places;
  final bool moreEvents;
  final bool moreMessages;
  final bool morePlaces;

  bool get isEmpty => events.isEmpty && messages.isEmpty && places.isEmpty;

  /// How many of [kind] were found.
  int count(SearchKind kind) => switch (kind) {
    SearchKind.events => events.length,
    SearchKind.messages => messages.length,
    SearchKind.places => places.length,
  };

  /// Whether the server had more of [kind] than it sent.
  bool hasMore(SearchKind kind) => switch (kind) {
    SearchKind.events => moreEvents,
    SearchKind.messages => moreMessages,
    SearchKind.places => morePlaces,
  };
}

/// The three kinds of thing search finds, each under its own heading.
enum SearchKind { events, messages, places }

Iterable<Map<String, dynamic>> _rows(Object? list) => [
  for (final row in list as List? ?? const [])
    (row as Map).cast<String, dynamic>(),
];

/// Text with something in it, or null.
String? _words(Object? text) =>
    text is String && text.trim().isNotEmpty ? text : null;

EventStart? _start(Object? at, Object? on) {
  if (at is String) return StartsAt(DateTime.parse(at));
  if (on is String) return StartsOn(CalendarDay.parse(on));
  return null;
}
