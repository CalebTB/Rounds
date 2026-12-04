// What Create event and Edit event send: a day and time on the phone's
// clock become an exact moment, a day alone stays a day, and Edit opens an
// event at the day and time this phone's clock reads (decision "Times",
// Nov 26).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/fake_time_zone.dart';

const _dec5 = CalendarDay(2026, 12, 5);
const _eightPm = ClockTime(20, 0);

Event _saved(EventDraft draft, EventStart start) => Event(
  id: 'event-1',
  groupId: 'group-1',
  creatorId: 'sam',
  title: draft.title,
  note: draft.note,
  start: start,
  // Not read here: only past events read it.
  endsAt: DateTime.utc(2027),
  placeName: draft.placeName,
  address: draft.address,
  secretSanta: draft.secretSanta,
  bringListOn: draft.bringList,
  createdAt: DateTime.utc(2026, 11, 28, 18),
);

void main() {
  group('a day and a time', () {
    final draft = EventDraft(title: 'Holiday swap', day: _dec5, time: _eightPm);

    test('8 PM Central on Dec 5 is stored as 02:00Z on Dec 6', () {
      expect(
        draft.startIn(FakeTimeZone.central),
        StartsAt(DateTime.utc(2026, 12, 6, 2)),
      );
    });

    test('a phone set to Eastern shows 9 PM for an event made at 8 PM '
        'Central', () {
      final start = draft.startIn(FakeTimeZone.central);
      expect(start.dayIn(FakeTimeZone.eastern), _dec5);
      expect(start.timeIn(FakeTimeZone.eastern), const ClockTime(21, 0));
      expect(start.timeIn(FakeTimeZone.central), _eightPm);
    });

    test('late in the evening, the date tile follows the phone\'s date', () {
      final late = EventDraft(
        title: 'Late one',
        day: _dec5,
        time: const ClockTime(23, 30),
      ).startIn(FakeTimeZone.central);
      expect(late.dayIn(FakeTimeZone.central), _dec5);
      expect(late.dayIn(FakeTimeZone.eastern), const CalendarDay(2026, 12, 6));
      expect(late.timeIn(FakeTimeZone.eastern), const ClockTime(0, 30));
    });
  });

  group('a day and no time', () {
    final draft = EventDraft(title: 'Holiday swap', day: _dec5);

    test('stays Dec 5, the same date for everyone', () {
      expect(draft.startIn(FakeTimeZone.central), const StartsOn(_dec5));
      expect(draft.startIn(FakeTimeZone.eastern), const StartsOn(_dec5));
      final start = draft.startIn(FakeTimeZone.central);
      expect(start.dayIn(FakeTimeZone.central), _dec5);
      expect(start.dayIn(FakeTimeZone.eastern), _dec5);
      expect(start.timeIn(FakeTimeZone.eastern), isNull);
    });
  });

  group('Edit event', () {
    test('opens a timed event at the day and time this phone reads, and '
        'saving it unchanged keeps the moment', () {
      final made = EventDraft(
        title: 'Holiday swap',
        day: _dec5,
        time: _eightPm,
        placeName: 'Priya\'s',
        address: '12 Elm Street',
        note: 'Bring a gift',
        secretSanta: true,
        bringList: true,
      );
      final event = _saved(made, made.startIn(FakeTimeZone.central));

      final inCentral = EventDraft.fromEvent(event, FakeTimeZone.central);
      expect(inCentral, made);

      final inEastern = EventDraft.fromEvent(event, FakeTimeZone.eastern);
      expect(inEastern.day, _dec5);
      expect(inEastern.time, const ClockTime(21, 0));
      expect(inEastern.placeName, 'Priya\'s');
      expect(inEastern.address, '12 Elm Street');
      expect(inEastern.note, 'Bring a gift');
      expect(inEastern.secretSanta, isTrue);
      expect(inEastern.bringList, isTrue);
      expect(
        inEastern.startIn(FakeTimeZone.eastern),
        StartsAt(DateTime.utc(2026, 12, 6, 2)),
      );
    });

    test('opens an all-day event at its day, with no time', () {
      final made = EventDraft(title: 'Holiday swap', day: _dec5);
      final event = _saved(made, made.startIn(FakeTimeZone.central));

      final opened = EventDraft.fromEvent(event, FakeTimeZone.eastern);
      expect(opened.day, _dec5);
      expect(opened.time, isNull);
      expect(opened, made);
    });

    test('a time cleared goes back to a day only (decision 10)', () {
      final made = EventDraft(
        title: 'Holiday swap',
        day: _dec5,
        time: _eightPm,
      );
      final event = _saved(made, made.startIn(FakeTimeZone.central));
      final opened = EventDraft.fromEvent(event, FakeTimeZone.central);

      final cleared = EventDraft(title: opened.title, day: opened.day);
      expect(cleared.startIn(FakeTimeZone.central), const StartsOn(_dec5));
    });
  });

  test('trims every text, and an optional one left empty is none', () {
    final draft = EventDraft(
      title: '  Holiday swap \n',
      day: _dec5,
      note: ' \n ',
      placeName: ' Priya\'s ',
      address: '',
    );
    expect(draft.title, 'Holiday swap');
    expect(draft.note, isNull);
    expect(draft.placeName, 'Priya\'s');
    expect(draft.address, isNull);
    expect(draft.secretSanta, isFalse);
    expect(draft.bringList, isFalse);
  });
}
