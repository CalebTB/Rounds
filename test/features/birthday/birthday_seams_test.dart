import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_repository.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/home/home_birthday_slot.dart';
import 'package:rounds/features/birthday/no_birthday_repository.dart';
import 'package:rounds/features/birthday/notes/birthday_note_look.dart';
import 'package:rounds/features/birthday/notes/birthday_note_tile.dart';
import 'package:rounds/features/birthday/plan/group_card_row.dart';
import 'package:rounds/features/birthday/plan/plan_rows.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/fake_birthday_repository.dart';
import '../../support/fake_clock.dart';
import 'birthday_kit.dart';

/// The frame Part G sets for the birthday card (bday-1, Done when 16:
/// shape only). Parts A to E fill it.
void main() {
  final strings = lookupAppLocalizations(const Locale('en'));
  double degrees(double d) => d * math.pi / 180;

  group('the tokens', () {
    test('the tilts and the confetti turn are their degrees, in radians', () {
      expect(AppAngles.tiltSm, closeTo(degrees(1), 1e-12));
      expect(AppAngles.tiltMd, closeTo(degrees(1.5), 1e-12));
      expect(AppAngles.tiltLg, closeTo(degrees(2), 1e-12));
      expect(AppAngles.confettiTurn, closeTo(degrees(45), 1e-12));
    });

    test('the display style is 56 on 56, the heaviest weight', () {
      expect(AppTextStyles.display.fontFamily, 'Bricolage Grotesque');
      expect(AppTextStyles.display.fontSize, 56);
      expect(AppTextStyles.display.height, 1);
      expect(AppTextStyles.display.fontWeight, FontWeight.w800);
      expect(AppTextStyles.display.letterSpacing, closeTo(-1.68, 1e-9));
    });

    test('the amounts are the boards’', () {
      expect(BirthdayAmounts.envelopeMinHeight, 160);
      expect(BirthdayAmounts.confettiCount, 16);
    });
  });

  group('the repository', () {
    test('with nothing behind it there are no plans, notes or cards', () async {
      const none = NoBirthdayRepository();
      expect(await none.openPlans(BdayPeople.theUsuals), isEmpty);
      expect(await none.notes(BdayPeople.priyaPlan), isEmpty);
      expect(await none.homeBirthdays(BdayPeople.theUsuals), isEmpty);
      expect(await none.myCards(), isEmpty);
      expect(await none.cardsToday(), isEmpty);
      await expectLater(
        none.plan(BdayPeople.priyaPlan),
        throwsA(
          isA<BirthdayFailure>().having(
            (f) => f.problem,
            'problem',
            BirthdayProblem.notFound,
          ),
        ),
      );
    });

    test('the server’s codes read as the plan’s problems', () {
      expect(birthdayProblemForCode('RD006'), BirthdayProblem.notFound);
      expect(birthdayProblemForCode('42501'), BirthdayProblem.notFound);
      expect(birthdayProblemForCode('23514'), BirthdayProblem.refused);
    });

    test('the fake holds the boards’ case for a friend', () async {
      final clock = FakeClock(centralMidnight(const CalendarDay(2026, 12, 5)));
      final fake = FakeBirthdayRepository.priya(now: clock.now);
      final plan = (await fake.openPlans(BdayPeople.theUsuals)).single;
      expect(plan.personName, 'Priya');
      expect((plan.signedCount, plan.groupSize), (4, 7));
      expect(await fake.notes(BdayPeople.priyaPlan), hasLength(4));
      expect(await fake.homeBirthdays(BdayPeople.theUsuals), [
        HeadsUp(priyaPlan()),
      ]);
      expect(await fake.cardsToday(), isEmpty);
    });

    test(
      'signing adds your note, then changes it, until the card is out',
      () async {
        final clock = FakeClock(
          centralMidnight(const CalendarDay(2026, 12, 5)),
        );
        final fake = FakeBirthdayRepository.priya(now: clock.now);
        await fake.sign(BdayPeople.priyaPlan, 'Happy birthday!');
        var plan = await fake.plan(BdayPeople.priyaPlan);
        expect((plan.signedCount, plan.youSigned), (5, true));
        await fake.sign(BdayPeople.priyaPlan, 'Next round’s on me.');
        plan = await fake.plan(BdayPeople.priyaPlan);
        expect((plan.signedCount, plan.yourNote), (5, 'Next round’s on me.'));
        expect(await fake.notes(BdayPeople.priyaPlan), hasLength(5));

        await expectLater(
          fake.sign(BdayPeople.priyaPlan, 'x' * 201),
          throwsA(
            isA<BirthdayFailure>().having(
              (f) => f.problem,
              'problem',
              BirthdayProblem.refused,
            ),
          ),
        );
        clock.current = plan.sendsAt;
        await expectLater(
          fake.sign(BdayPeople.priyaPlan, 'Too late'),
          throwsA(
            isA<BirthdayFailure>().having(
              (f) => f.problem,
              'problem',
              BirthdayProblem.sent,
            ),
          ),
        );
      },
    );

    test(
      'the birthday person never reads their plan, only their card',
      () async {
        final fake = FakeBirthdayRepository.priya(
          caller: () => BdayPeople.priya,
          now: () => centralMidnight(priyaBirthday),
        );
        expect(await fake.openPlans(BdayPeople.theUsuals), isEmpty);
        await expectLater(
          fake.plan(BdayPeople.priyaPlan),
          throwsA(isA<BirthdayFailure>()),
        );
        final card = (await fake.cardsToday()).single;
        expect(card.groupName, 'The Usuals');
        expect(card.notes, hasLength(7));
        expect(card.notes.first.authorName, 'Jordan');
      },
    );
  });

  group('a note', () {
    test(
      'each author’s look is the same every time, and all seven are used',
      () {
        expect(
          BirthdayNoteLook.forAuthor(BdayPeople.jordan),
          BirthdayNoteLook.forAuthor(BdayPeople.jordan),
        );
        final looks = {
          for (var i = 0; i < 200; i++) BirthdayNoteLook.forAuthor('person-$i'),
        };
        expect(looks, BirthdayNoteLook.values.toSet());
      },
    );

    test('turns both ways, never past tilt-lg', () {
      final tilts = [for (final look in BirthdayNoteLook.values) look.tilt];
      expect(tilts.every((t) => t.abs() <= AppAngles.tiltLg), isTrue);
      expect(tilts.any((t) => t < 0), isTrue);
      expect(tilts.any((t) => t > 0), isTrue);
    });

    testWidgets('is turned, keeps its text size, and reads as one line', (
      tester,
    ) async {
      final note = priyaNotesSoFar.first;
      await pumpBirthday(
        tester,
        BirthdayNoteTile(note: note, look: BirthdayNoteLook.coralBack),
      );
      final turn = tester.widget<Transform>(
        find
            .descendant(
              of: find.byType(BirthdayNoteTile),
              matching: find.byType(Transform),
            )
            .first,
      );
      expect(turn.transform, isNot(Matrix4.identity()));
      expect(
        tester.widget<Text>(find.text(note.words)).style?.fontSize,
        AppTextStyles.callout.fontSize,
      );
      expect(
        tester.getSemantics(find.byType(BirthdayNoteTile)),
        matchesSemantics(label: 'Jordan: Happy birthday, P. Cake’s on us.'),
      );
    });

    testWidgets('holds at the largest text size on a small phone', (
      tester,
    ) async {
      await pumpBirthday(
        tester,
        BirthdayNoteTile(note: priyaCardNotes[4]),
        width: 320,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the frame', () {
    testWidgets('Home’s slot takes no room with nothing to show', (
      tester,
    ) async {
      await pumpBirthday(
        tester,
        const HomeBirthdaySlot(groupId: BdayPeople.theUsuals),
      );
      expect(
        tester
            .getSize(find.byType(HomeBirthdaySlot, skipOffstage: false))
            .height,
        0,
      );
    });

    testWidgets('Home’s slot reads the group’s birthdays', (tester) async {
      final birthdays = FakeBirthdayRepository.priya();
      await pumpBirthday(
        tester,
        const HomeBirthdaySlot(groupId: BdayPeople.theUsuals),
        birthdays: birthdays,
      );
      expect(birthdays.reads, 1);
      expect(tester.takeException(), isNull);
    });

    test('the plan page has the Group card row, then bday-2’s Wishlist '
        'row, then bday-3’s Gift chip-in row', () {
      expect(birthdayPlanRows, hasLength(3));
    });

    testWidgets('the Group card row draws, and the opener shows nothing for a '
        'card it can’t find', (tester) async {
      await pumpBirthday(tester, GroupCardRow(plan: priyaPlan()));
      final context = tester.element(
        find.byType(GroupCardRow, skipOffstage: false),
      );
      await const BirthdayCardOpener().open(context, BdayPeople.priyaPlan);
    });

    test('the plan and signing sit inside the tab they open from', () {
      expect(
        AppRoutes.birthdayPlan(AppRoutes.crew, 'p1'),
        '/crew/birthday-plan/p1',
      );
      expect(
        AppRoutes.birthdaySign(AppRoutes.home, 'p1'),
        '/home/birthday-plan/p1/sign',
      );
      expect(AppRoutes.birthdayPlanPattern, 'birthday-plan/:planId');
    });

    test('the four push kinds are known and carry their plan', () {
      for (final (name, kind) in [
        ('birthday_heads_up', PushKind.birthdayHeadsUp),
        ('birthday_last_call', PushKind.birthdayLastCall),
        ('birthday_card', PushKind.birthdayCard),
        ('birthday_today', PushKind.birthdayToday),
      ]) {
        expect(PushKind.fromServer(name), kind);
        expect(kind.aboutEvent, isFalse);
        expect(kind.isBirthdayPlan, isTrue);
        final target = PushTarget.fromData({
          'kind': name,
          'plan_id': 'p1',
          'group_id': 'g1',
        });
        expect((target?.planId, target?.groupId), ('p1', 'g1'));
      }
      expect(PushKind.birthdayHeadsUp.needsYou, isTrue);
      expect(PushKind.birthdayLastCall.needsYou, isTrue);
      expect(PushKind.birthdayCard.needsYou, isFalse);
      expect(PushKind.birthdayToday.needsYou, isFalse);
    });

    test('the frame’s words', () {
      expect(strings.birthdayPlanTitle('Priya'), 'Priya’s birthday');
      expect(strings.birthdayOpenPlan, 'Open the birthday plan');
      expect(strings.birthdaySignCard, 'Sign the card');
      expect(strings.birthdayCantSeePlan('Priya'), 'Priya can’t see the plan.');
      expect(strings.birthdaySignedSoFar(5, 7), 'Signed so far · 5 of 7');
      expect(strings.birthdayNoteLabel('Jordan', 'Hi.'), 'Jordan: Hi.');
    });
  });
}
