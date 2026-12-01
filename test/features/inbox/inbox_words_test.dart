// How the bell's list words its rows (MvpInbox), with a fixed clock and the
// phone put in a zone (FakeTimeZone): each kind's sentence with the
// person's name apart for bold, the event's start on this phone (an 8 PM
// Central event reads 9 PM on a phone in Eastern, the Done-when line), and
// when each row came, from "Just now" to a date in an earlier year.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/fake_time_zone.dart';
import 'inbox_test_kit.dart';

/// [item]'s sentence on a phone in [phone], 12-hour unless told.
String said(
  InboxItem item, {
  FakeTimeZone phone = zone,
  bool twentyFourHour = false,
}) => strings.inboxSentenceText(item, phone, twentyFourHour: twentyFourHour);

/// When a row [ago] before 5 PM on Sat, Nov 28 in Central came, there.
String came(Duration ago, {bool twentyFourHour = false}) =>
    strings.inboxWhenCame(
      fivePmInCentral.subtract(ago),
      now: fivePmInCentral,
      zone: zone,
      twentyFourHour: twentyFourHour,
    );

/// 8 PM on Fri, Nov 27 in Central: the Done-when line's event.
final eightPmCentral = StartsAt(
  zone.momentAt(const CalendarDay(2026, 11, 27), const ClockTime(20, 0)),
);

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  group('sentences', () {
    test('a new event, as MvpInbox draws it: the name apart for bold, then '
        'the title and the day', () {
      final words = strings.inboxSentence(
        inboxRow(),
        zone,
        twentyFourHour: false,
      );
      expect(words.before, '');
      expect(words.name, 'Jordan');
      expect(words.after, ' invited you to Holiday party, Sat, Dec 12.');
    });

    test('a name inside the title is left in the title', () {
      final words = strings.inboxSentence(
        inboxRow(title: 'Jordan’s birthday'),
        zone,
        twentyFourHour: false,
      );
      expect(words.name, 'Jordan');
      expect(words.after, ' invited you to Jordan’s birthday, Sat, Dec 12.');
    });

    test('a name that wasn\'t kept reads "Someone"', () {
      final row = inboxRow();
      final nameless = InboxItem(
        id: row.id,
        kind: row.kind,
        eventId: row.eventId,
        actorId: row.actorId,
        title: row.title,
        start: row.start,
        createdAt: row.createdAt,
      );
      expect(
        strings.inboxSentence(nameless, zone, twentyFourHour: false).name,
        strings.inboxSomeone,
      );
    });

    test('each kind', () {
      final moved = {InboxChange.time};
      final place = {InboxChange.place};
      expect(
        said(inboxRow()),
        'Jordan invited you to Holiday party, Sat, '
        'Dec 12.',
      );
      expect(
        said(inboxRow(kind: PushKind.eventChanged, changed: moved)),
        'Jordan moved Holiday party to Sat, Dec 12 at 8 PM.',
      );
      expect(
        said(inboxRow(kind: PushKind.eventChanged, changed: place)),
        'Jordan changed the place for Holiday party.',
      );
      expect(
        said(
          inboxRow(kind: PushKind.eventChanged, changed: {...moved, ...place}),
        ),
        'Jordan moved Holiday party to Sat, Dec 12 at 8 PM, at a new place.',
      );
      expect(
        said(inboxRow(kind: PushKind.eventChanged)),
        'Jordan changed Holiday party.',
      );
      expect(
        said(inboxRow(kind: PushKind.eventCancelled)),
        'Jordan cancelled Holiday party, Sat, Dec 12.',
      );
      expect(
        said(inboxRow(kind: PushKind.rsvpNudge)),
        'Jordan nudged you to reply to Holiday party, Sat, Dec 12.',
      );
      expect(
        said(inboxRow(kind: PushKind.santaNudge)),
        'Jordan nudged you to answer the Secret Santa for Holiday party.',
      );
      expect(
        said(inboxRow(kind: PushKind.santaDrawn)),
        'Jordan drew names for the Secret Santa at Holiday party.',
      );
      InboxItem reminder(ReminderLead lead) =>
          inboxRow(kind: PushKind.reminder, noActor: true, lead: lead);
      expect(
        said(reminder(ReminderLead.week)),
        'Holiday party is a week away, Sat, Dec 12 at 8 PM.',
      );
      expect(
        said(reminder(ReminderLead.day)),
        'Holiday party is a day away, Sat, Dec 12 at 8 PM.',
      );
      expect(
        said(reminder(ReminderLead.hours)),
        'Holiday party starts in 2 hours, at 8 PM.',
      );
      expect(
        strings
            .inboxSentence(
              reminder(ReminderLead.day),
              zone,
              twentyFourHour: false,
            )
            .name,
        isNull,
      );
    });

    test('an 8 PM Central event reads 9 PM on a phone in Eastern', () {
      final hours = inboxRow(
        kind: PushKind.reminder,
        noActor: true,
        lead: ReminderLead.hours,
        title: 'Friendsgiving',
        start: eightPmCentral,
      );
      expect(said(hours), 'Friendsgiving starts in 2 hours, at 8 PM.');
      expect(
        said(hours, phone: FakeTimeZone.eastern),
        'Friendsgiving starts in 2 hours, at 9 PM.',
      );
      expect(
        said(
          inboxRow(
            kind: PushKind.eventChanged,
            changed: {InboxChange.time},
            title: 'Friendsgiving',
            start: eightPmCentral,
          ),
          phone: FakeTimeZone.eastern,
        ),
        'Jordan moved Friendsgiving to Fri, Nov 27 at 9 PM.',
      );
    });

    test('a late event\'s day is the phone\'s: 11:30 PM Central is Sunday '
        'in Eastern', () {
      final late = StartsAt(
        zone.momentAt(const CalendarDay(2026, 12, 12), const ClockTime(23, 30)),
      );
      expect(
        said(inboxRow(start: late), phone: FakeTimeZone.eastern),
        'Jordan invited you to Holiday party, Sun, Dec 13.',
      );
      expect(
        said(
          inboxRow(
            kind: PushKind.reminder,
            noActor: true,
            lead: ReminderLead.day,
            start: late,
          ),
          phone: FakeTimeZone.eastern,
        ),
        'Holiday party is a day away, Sun, Dec 13 at 12:30 AM.',
      );
    });

    test('a day with no time reads the same date everywhere, with no time', () {
      const day = StartsOn(CalendarDay(2026, 11, 21));
      for (final phone in [zone, FakeTimeZone.eastern]) {
        expect(
          said(
            inboxRow(
              kind: PushKind.eventChanged,
              changed: {InboxChange.time},
              start: day,
            ),
            phone: phone,
          ),
          'Jordan moved Holiday party to Sat, Nov 21.',
        );
        expect(
          said(
            inboxRow(
              kind: PushKind.reminder,
              noActor: true,
              lead: ReminderLead.week,
              start: day,
            ),
            phone: phone,
          ),
          'Holiday party is a week away, Sat, Nov 21.',
        );
      }
    });

    test('a phone set to 24-hour time writes 20:00', () {
      expect(
        said(
          inboxRow(
            kind: PushKind.reminder,
            noActor: true,
            lead: ReminderLead.hours,
          ),
          twentyFourHour: true,
        ),
        'Holiday party starts in 2 hours, at 20:00.',
      );
    });
  });

  group('when a row came', () {
    test('minutes and hours ago, then the time earlier today', () {
      expect(came(const Duration(seconds: 30)), 'Just now');
      expect(came(const Duration(minutes: 1)), '1 minute ago');
      expect(came(const Duration(minutes: 59)), '59 minutes ago');
      expect(came(const Duration(hours: 1)), '1 hour ago');
      expect(came(const Duration(hours: 2)), '2 hours ago');
      expect(came(const Duration(hours: 3, minutes: 59)), '3 hours ago');
      expect(
        came(const Duration(hours: 4, minutes: 20)),
        '12:40 PM',
        reason: 'MvpInbox: 2 hours ago, 3 hours ago, then 12:40 PM',
      );
      expect(came(const Duration(hours: 5)), '12 PM');
      expect(
        came(const Duration(hours: 4, minutes: 20), twentyFourHour: true),
        '12:40',
      );
    });

    test(
      'yesterday, the weekday within the week, last week, then the date',
      () {
        // Sat, Nov 28 at 5 PM in Central.
        expect(came(const Duration(hours: 17, minutes: 1)), 'Yesterday');
        expect(came(const Duration(days: 2)), 'Thursday');
        expect(came(const Duration(days: 5)), 'Monday');
        expect(came(const Duration(days: 6)), 'Sunday');
        expect(came(const Duration(days: 7)), 'Last week');
        expect(came(const Duration(days: 13)), 'Last week');
        expect(came(const Duration(days: 14)), 'Nov 14');
        expect(came(const Duration(days: 400)), 'Oct 24, 2025');
      },
    );

    test('days are the phone\'s calendar\'s', () {
      // 11:30 PM Friday in Central is 12:30 AM Saturday in Eastern.
      final friday = zone.momentAt(
        const CalendarDay(2026, 11, 27),
        const ClockTime(23, 30),
      );
      String at(FakeTimeZone phone) => strings.inboxWhenCame(
        friday,
        now: fivePmInCentral,
        zone: phone,
        twentyFourHour: false,
      );
      expect(at(zone), 'Yesterday');
      expect(at(FakeTimeZone.eastern), '12:30 AM');
    });
  });
}
