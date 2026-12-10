// The parts of Sprint 17's one-offs: where the setup gate stands with a
// one-off, the guest link, Over, the selector's line and the one-off's
// guest list.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/setup/setup_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off.dart';
import 'package:rounds/features/one_offs/one_off_guest_list.dart';
import 'package:rounds/features/one_offs/one_off_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';

void main() {
  final now = DateTime.utc(2026, 11, 28, 12);
  setUpAll(() => initializeDateFormatting('en'));

  group('SetupStatus', () {
    const base = SetupStatus(
      personId: 'sam',
      hasProfile: true,
      groupIds: ['g1'],
      groupId: 'g1',
    );

    test('inside a one-off the group stays, to go back to', () {
      final inside = base.inOneOff('e1');
      expect(inside.oneOffId, 'e1');
      expect(inside.groupId, 'g1');
      expect(inside.selecting('g1').oneOffId, isNull);
      expect(inside.withoutOneOff('e1'), base);
      expect(inside.withoutOneOff('other'), inside);
    });

    test(
      'a one-off and no group is ready for the tabs; leaving it is Join',
      () {
        const none = SetupStatus(personId: 'sam', hasProfile: true);
        SetupStage stage(SetupStatus status) =>
            setupStageOf(personId: 'sam', status: AsyncData(status));
        expect(stage(none), SetupStage.needsGroup);
        expect(stage(none.inOneOff('e1')), SetupStage.ready);
        expect(
          stage(none.inOneOff('e1').withoutOneOff('e1')),
          SetupStage.needsGroup,
        );
      },
    );
  });

  test('the guest link is the app\'s scheme until the domain is set', () {
    expect(EventLinks.build('ABCD2345').toString(), 'rounds://e/ABCD2345');
  });

  group('OneOff', () {
    OneOff oneOff({required DateTime ends, bool cancelled = false}) => OneOff(
      eventId: 'e1',
      title: 'Game night',
      startsAt: ends.subtract(const Duration(hours: 4)),
      endsAt: ends,
      muted: false,
      isHost: true,
      cancelled: cancelled,
    );

    test('is Over once its day ends, or once cancelled', () {
      expect(oneOff(ends: now).isOverAt(now), isTrue);
      expect(
        oneOff(ends: now.add(const Duration(hours: 1))).isOverAt(now),
        isFalse,
      );
      expect(
        oneOff(
          ends: now.add(const Duration(hours: 1)),
          cancelled: true,
        ).isOverAt(now),
        isTrue,
      );
    });

    test('its selector line says Over, hosting, or the day', () {
      const zone = FakeTimeZone(Duration.zero);
      final over = oneOff(ends: now);
      final soon = oneOff(ends: now.add(const Duration(days: 1)));
      String line(OneOff one) => oneOffSelectorLine(
        one,
        strings: strings,
        zone: zone,
        now: now,
        locale: 'en',
      );
      expect(line(over), strings.groupSelectorOneOffOver('Sat, Nov 28'));
      expect(line(soon), strings.groupSelectorOneOffHosting('Sun, Nov 29'));
      final guest = OneOff(
        eventId: 'e2',
        title: 'Housewarming',
        startsAt: DateTime.utc(2026, 12, 5, 19),
        endsAt: DateTime.utc(2026, 12, 6),
        muted: false,
        isHost: false,
      );
      expect(line(guest), 'Sat, Dec 5');
    });
  });

  test('a one-off\'s guest list puts everyone in a part by answer, the '
      'host first, then you, and counts plus-ones', () {
    final event = Event(
      id: 'e1',
      groupId: null,
      creatorId: 'maya',
      title: 'Housewarming',
      start: StartsAt(now),
      endsAt: now,
      secretSanta: false,
      createdAt: now,
      guestsOn: true,
    );
    final list = oneOffGuestList(
      event: event,
      personId: 'sam',
      people: const [
        EventPerson(
          kind: EventPersonKind.member,
          userId: 'maya',
          displayName: 'Maya',
          isHost: true,
          answer: RsvpResponse.going,
        ),
        EventPerson(
          kind: EventPersonKind.guest,
          guestId: 'g-alex',
          displayName: 'Alex',
          isHost: false,
        ),
        EventPerson(
          kind: EventPersonKind.guest,
          guestId: 'g-priya',
          displayName: 'Priya',
          isHost: false,
          answer: RsvpResponse.going,
          plusOnes: 1,
        ),
        EventPerson(
          kind: EventPersonKind.guest,
          userId: 'sam',
          guestId: 'g-sam',
          displayName: 'Sam',
          isHost: false,
          answer: RsvpResponse.going,
        ),
      ],
    );
    expect(
      [for (final row in list.going) row.member.firstName],
      ['Maya', 'Sam', 'Priya'],
    );
    expect(list.going[1].isYou, isTrue);
    expect(list.goingCount, 4);
    expect([for (final row in list.noReply) row.member.firstName], ['Alex']);
  });
}
