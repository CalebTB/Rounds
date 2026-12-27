// Reading `search_group`'s answer (search-1 Part A's contract).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/search/search_from.dart';
import 'package:rounds/features/search/search_results.dart';

void main() {
  test('reads events, messages, places and whether there were more', () {
    final results = SearchResults.fromJson({
      'events': [
        {
          'id': 'e1',
          'title': 'Polar plunge',
          'status': 'scheduled',
          'starts_at': '2027-01-01T15:00:00+00:00',
          'starts_on': null,
          'place_name': 'Pine Lake',
          'address': '412 Shore Road, Springfield',
          'circle_id': null,
        },
        {
          'id': 'e2',
          'title': 'Lake clean-up',
          'status': 'cancelled',
          'starts_at': null,
          'starts_on': '2026-06-06',
          'place_name': '',
          'address': null,
          'circle_id': 'c1',
        },
        {
          'id': 'e3',
          'title': 'Lake weekend',
          'status': 'polling',
          'starts_at': null,
          'starts_on': null,
          'place_name': null,
          'address': null,
          'circle_id': null,
        },
      ],
      'messages': [
        {
          'id': 'm1',
          'chat': 'crew',
          'event_id': null,
          'event_title': null,
          'user_id': 'u1',
          'body': 'Lake day?',
          'created_at': '2026-11-28T18:22:00+00:00',
        },
        {
          'id': 'm2',
          'chat': 'event',
          'event_id': 'e1',
          'event_title': 'Polar plunge',
          'user_id': null,
          'body': 'Not that lake',
          'created_at': '2026-11-24T18:22:00+00:00',
        },
      ],
      'places': [
        {
          'place_name': 'Pine Lake',
          'address': '412 Shore Road, Springfield',
          'event_count': 2,
          'last_event_id': 'e1',
          'last_starts_at': '2027-01-01T15:00:00+00:00',
          'last_starts_on': null,
        },
        {
          'place_name': null,
          'address': '9 Birch Loop, Millbrook',
          'event_count': 1,
          'last_event_id': 'e9',
          'last_starts_at': null,
          'last_starts_on': '2026-03-14',
        },
      ],
      'more': {'events': false, 'messages': true, 'places': false},
    });

    expect(results.events.map((e) => e.title), [
      'Polar plunge',
      'Lake clean-up',
      'Lake weekend',
    ]);
    expect(results.events[0].start, StartsAt(DateTime.utc(2027, 1, 1, 15)));
    expect(results.events[0].placeName, 'Pine Lake');
    expect(results.events[1].isCancelled, isTrue);
    expect(results.events[1].start, StartsOn(const CalendarDay(2026, 6, 6)));
    expect(results.events[1].placeName, isNull);
    expect(results.events[2].status, EventStatus.polling);
    expect(results.events[2].start, isNull);

    expect(results.messages[0].chat, FoundChat.crew);
    expect(results.messages[0].writerId, 'u1');
    expect(results.messages[0].writtenAt, DateTime.utc(2026, 11, 28, 18, 22));
    expect(results.messages[1].chat, FoundChat.event);
    expect(results.messages[1].eventTitle, 'Polar plunge');
    expect(results.messages[1].writerId, isNull);

    expect(results.places[0].title, 'Pine Lake');
    expect(results.places[0].line, '412 Shore Road, Springfield');
    expect(results.places[0].eventCount, 2);
    // A place with no name goes by its address, which isn't said twice.
    expect(results.places[1].title, '9 Birch Loop, Millbrook');
    expect(results.places[1].line, isNull);
    expect(
      results.places[1].lastStart,
      StartsOn(const CalendarDay(2026, 3, 14)),
    );

    expect(results.hasMore(SearchKind.messages), isTrue);
    expect(results.hasMore(SearchKind.events), isFalse);
    expect(results.count(SearchKind.places), 2);
    expect(results.isEmpty, isFalse);
  });

  test('an answer with nothing in it is empty', () {
    final results = SearchResults.fromJson({
      'events': <Object>[],
      'messages': <Object>[],
      'places': <Object>[],
      'more': {'events': false, 'messages': false, 'places': false},
    });
    expect(results.isEmpty, isTrue);
  });

  test('each screen leads with its own kind', () {
    expect(SearchFrom.events.order.first, SearchKind.events);
    expect(SearchFrom.crewChat.order.first, SearchKind.messages);
    expect(SearchFrom.fromWire('chat'), SearchFrom.crewChat);
    expect(SearchFrom.fromWire('events'), SearchFrom.events);
    expect(SearchFrom.fromWire(null), SearchFrom.events);
  });
}
