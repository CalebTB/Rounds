// bday-1, Part B: where a friend's birthday plan's pushes and bell rows
// open (Builds 10 and 18, Decided 7), the rows' words, and how the plan's
// days are worded.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/features/birthday/plan/birthday_plan_words.dart';
import 'package:rounds/features/birthday/plan/group_card_row.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_time_zone.dart';
import 'friends_world.dart';

final jordan = testPeople[1];

/// A bell row of [kind] about Jordan's plan in group-1, as Part A writes
/// it, with [data] over the usual.
Map<String, dynamic> row(
  String kind, {
  Map<String, dynamic> data = const {},
  String? groupId = 'group-1',
}) => {
  'id': 'n-$kind',
  'kind': kind,
  'event_id': null,
  'actor_id': jordan.id,
  'group_id': groupId,
  'data': {'actor_name': 'Jordan', 'plan_id': jordanPlanId, ...data},
  'created_at': '2026-12-01T15:00:00Z',
};

void main() {
  group('the pushes open (Builds 10 and 18)', () {
    test('the heads-up and the last call open the plan inside Home', () {
      for (final kind in [
        PushKind.birthdayHeadsUp,
        PushKind.birthdayLastCall,
      ]) {
        final target = PushTarget.fromData({
          'kind': kind.serverName,
          'plan_id': jordanPlanId,
          'group_id': 'group-1',
        })!;
        expect(target.planId, jordanPlanId);
        expect(
          target.location,
          AppRoutes.birthdayPlan(AppRoutes.home, jordanPlanId),
        );
        expect(target.opensTab, isFalse);
        // Without the plan, Home.
        expect(
          PushTarget(kind: kind, groupId: 'group-1').location,
          AppRoutes.home,
        );
      }
    });

    test('a friend’s birthday today opens their group’s crew chat', () {
      final target = PushTarget.fromData({
        'kind': 'birthday_today',
        'plan_id': jordanPlanId,
        'group_id': 'group-1',
      })!;
      expect(target.location, AppRoutes.crewChatOn(AppRoutes.home, 'group-1'));
      expect(
        const PushTarget(kind: PushKind.birthdayToday).location,
        AppRoutes.home,
      );
    });
  });

  group('the bell rows (Decided 7)', () {
    test('the heads-up’s and last call’s rows are read with the friend and '
        'the plan, and open it', () {
      for (final kind in ['birthday_heads_up', 'birthday_last_call']) {
        final item = InboxRowReader.read(
          row(kind, data: {'birthday': '2026-12-15'}),
        );
        expect(item, isNotNull, reason: kind);
        expect(item!.planId, jordanPlanId);
        expect(item.actorName, 'Jordan');
        expect(item.asks, isNull);
        expect(
          item.target.location,
          AppRoutes.birthdayPlan(AppRoutes.home, jordanPlanId),
        );
        // Without the plan or the friend's name, left out.
        expect(InboxRowReader.read(row(kind, data: {'plan_id': null})), isNull);
        expect(
          InboxRowReader.read(row(kind, data: {'actor_name': null})),
          isNull,
        );
      }
    });

    test('the day’s row opens the crew chat, and needs its group', () {
      final item = InboxRowReader.read(
        row('birthday_today', data: {'sent': true, 'note_count': 3}),
      )!;
      expect(
        item.target.location,
        AppRoutes.crewChatOn(AppRoutes.home, 'group-1'),
      );
      expect(InboxRowReader.read(row('birthday_today', groupId: null)), isNull);
    });

    test('the card’s push leaves no row', () {
      expect(InboxRowReader.read(row('birthday_card')), isNull);
    });

    test('their words, the friend in bold', () {
      final zone = FakeTimeZone.central;
      String text(String kind) => strings.inboxSentenceText(
        InboxRowReader.read(row(kind))!,
        zone,
        twentyFourHour: false,
      );
      expect(
        text('birthday_heads_up'),
        'Jordan’s birthday is in 2 weeks. There’s a card to sign and a '
        'wishlist to look at.',
      );
      expect(
        text('birthday_last_call'),
        'Jordan’s card goes out tomorrow. Add yours before it goes.',
      );
      expect(
        text('birthday_today'),
        'It’s Jordan’s birthday. Say happy birthday in crew chat.',
      );
      final words = strings.inboxSentence(
        InboxRowReader.read(row('birthday_today'))!,
        zone,
        twentyFourHour: false,
      );
      expect(words.name, 'Jordan');
      expect(words.before, 'It’s ');
    });

    test('a birthday plan’s row has no day', () {
      for (final kind in PushKind.values.where((k) => k.isBirthdayPlan)) {
        expect(InboxItem.hasDay(kind), isFalse);
      }
    });
  });

  group('the plan’s words', () {
    test('how long until it: today, tomorrow, whole weeks, else days', () {
      expect(strings.birthdayWhen(0), 'today');
      expect(strings.birthdayWhen(1), 'tomorrow');
      expect(strings.birthdayWhen(7), 'in a week');
      expect(strings.birthdayWhen(14), 'in 2 weeks');
      expect(strings.birthdayWhen(13), 'in 13 days');
    });

    test('the plan stays open until a week after the day, whatever the '
        'clocks do', () {
      final plan = jordanPlan('group-1');
      expect(birthdayPlanLastDay(plan), const CalendarDay(2026, 12, 22));
    });

    test('the Group card row’s line, before, after, and with nobody '
        'signed', () {
      final zone = FakeTimeZone.central;
      final dec5 = zone.momentAt(const CalendarDay(2026, 12, 5));
      expect(
        groupCardLine(strings, jordanPlan('g'), now: dec5),
        '1 of 3 have signed. You haven’t yet.',
      );
      expect(
        groupCardLine(
          strings,
          jordanPlan('g', signedCount: 2, youSigned: true),
          now: dec5,
        ),
        '2 of 3 have signed, you included.',
      );
      final sent = zone.momentAt(jordanBirthday);
      expect(
        groupCardLine(
          strings,
          jordanPlan('g', signedCount: 1, sentAt: sent),
          now: sent,
        ),
        'Sent with 1 message',
      );
      expect(
        groupCardLine(
          strings,
          jordanPlan('g', signedCount: 0),
          now: zone.momentAt(const CalendarDay(2026, 12, 16)),
        ),
        'Nobody signed, so no card went out.',
      );
      // On the day itself a first late note can still send it.
      expect(
        groupCardLine(strings, jordanPlan('g', signedCount: 0), now: sent),
        '0 of 3 have signed. You haven’t yet.',
      );
    });
  });
}
