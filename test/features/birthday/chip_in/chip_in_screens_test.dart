// bday-3, Part B: the gift chip-in's screens on fakes. Done when 1 (start,
// and a second start refused), 2 (the chip-in and chipping in: the board's
// words, the pay links with the amount, Mark as paid, only what is marked
// paid counting), 4 (nothing touches money) and 5 (the organiser chips in
// too), with Decided 4 to 6 and 8's link, and the plan's row (Builds 7).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_form_screen.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_screen.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_words.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';
import 'package:rounds/features/birthday/plan/plan_rows.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_chip_in_repository.dart';
import '../../../support/fake_limits_repository.dart';
import 'chip_in_kit.dart';

Finder field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(EditableText),
);

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// Taps [text], then lets a second pass: long enough for a page to come
/// and go, short of a toast's lifetime, which `pumpAndSettle` would wait
/// out.
Future<void> tapThenLook(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('the plan\'s Gift chip-in row (Builds 1, 7)', () {
    testWidgets('reads "Start a chip-in" until someone does', (tester) async {
      await pumpChipIn(tester, ChipInWorld());
      expect(find.text('Gift chip-in'), findsOneWidget);
      expect(find.text('Start a chip-in'), findsOneWidget);
    });

    for (final (day, plan) in [
      ('before the day', priyaPlan()),
      ('after the day', priyaPlan(sentAt: centralMidnight(priyaBirthday))),
    ]) {
      testWidgets('reads the board\'s line $day', (tester) async {
        final world = ChipInWorld(
          plan: plan,
          chipIns: FakeChipInRepository.priya(),
        );
        await pumpChipIn(tester, world);
        expect(
          find.text('Stand mixer · \$140 of \$220 · Jordan’s organising'),
          findsOneWidget,
        );
      });
    }

    testWidgets('reads "You’re organising" for the organiser, and over the '
        'target "\$240 of \$220" (Decided 5)', (tester) async {
      final world = ChipInWorld.priya(me: BdayPeople.jordan);
      world.chipIns.chipIns[BdayPeople.priyaPlan] = priyaChipIn(
        me: BdayPeople.jordan,
        targetCents: 10000,
      );
      await pumpChipIn(tester, world);
      expect(
        find.text('Stand mixer · \$140 of \$100 · You’re organising'),
        findsOneWidget,
      );
    });

    testWidgets('is one of the plan page\'s rows', (tester) async {
      expect(birthdayPlanRows, hasLength(3));
    });

    testWidgets('opens the chip-in', (tester) async {
      await pumpChipIn(tester, ChipInWorld.priya());
      await tapText(tester, 'Gift chip-in');
      expect(find.byType(ChipInScreen), findsOneWidget);
      expect(find.text('Priya’s birthday'), findsOneWidget);
    });
  });

  group('Start a chip-in (Builds 2, Done when 1)', () {
    testWidgets('starts it with you as organiser, then opens it', (
      tester,
    ) async {
      final world = ChipInWorld();
      await pumpChipIn(tester, world);
      await tapText(tester, 'Start a chip-in');
      expect(find.text('Start a chip-in'), findsWidgets);
      expect(
        find.text(
          'You’re the organiser. Friends pay you with your pay links, and you '
          'buy the gift. Rounds never moves the money. Priya can’t see this.',
        ),
        findsOneWidget,
      );
      final start = find.widgetWithText(AppButton, 'Start the chip-in');
      expect(tester.widget<AppButton>(start).onPressed, isNull);

      await tester.enterText(field('The gift'), 'Stand mixer');
      await tester.enterText(
        field('Link, if there is one'),
        'example.com/mixer',
      );
      await tester.enterText(field('Target'), '220');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('\$220.00'), findsOneWidget);
      await tapText(tester, 'Start the chip-in');

      expect(world.chipIns.calls, [
        'start ${BdayPeople.priyaPlan} Stand mixer example.com/mixer 22000',
      ]);
      expect(find.byType(ChipInScreen), findsOneWidget);
      expect(find.text('You’re organising · example.com'), findsOneWidget);
      expect(find.text('Nobody has chipped in yet.'), findsOneWidget);
    });

    testWidgets('takes a shop link as long as a wish’s, and no longer', (
      tester,
    ) async {
      final world = ChipInWorld();
      await pumpChipIn(tester, world);
      await tapText(tester, 'Start a chip-in');
      final longest = 'https://example.com/'.padRight(
        fakeSantaLimits.linkUrl,
        'x',
      );
      await tester.enterText(field('The gift'), 'Stand mixer');
      await tester.enterText(field('Link, if there is one'), '${longest}y');
      await tester.enterText(field('Target'), '220');
      await tapText(tester, 'Start the chip-in');

      expect(world.chipIns.calls, [
        'start ${BdayPeople.priyaPlan} Stand mixer $longest 22000',
      ]);
      expect(find.text('You’re organising · example.com'), findsOneWidget);
    });

    testWidgets('a link that isn’t a web link says so and starts nothing', (
      tester,
    ) async {
      final world = ChipInWorld();
      await pumpChipIn(tester, world);
      await tapText(tester, 'Start a chip-in');
      const problem = 'That isn’t a web link. Copy it from the store’s page.';
      await tester.enterText(field('The gift'), 'Stand mixer');
      await tester.enterText(field('Target'), '220');
      for (final typed in ['sms://5551234', 'shop://mixer', 'the red one']) {
        await tester.enterText(field('Link, if there is one'), typed);
        await tester.pumpAndSettle();
        expect(find.text(problem), findsNothing, reason: typed);
        await tapText(tester, 'Start the chip-in');
        expect(find.text(problem), findsOneWidget, reason: typed);
      }
      expect(world.chipIns.calls, isEmpty);

      await tester.enterText(field('Link, if there is one'), '');
      await tapText(tester, 'Start the chip-in');
      expect(world.chipIns.calls, [
        'start ${BdayPeople.priyaPlan} Stand mixer  22000',
      ]);
    });

    testWidgets('a second start is refused and the first opens', (
      tester,
    ) async {
      final world = ChipInWorld();
      await pumpChipIn(tester, world);
      await tapText(tester, 'Start a chip-in');
      // Jordan starts one while the form is open.
      world.chipIns.chipIns[BdayPeople.priyaPlan] = priyaChipIn();
      await tester.enterText(field('The gift'), 'Vase');
      await tester.enterText(field('Target'), '50');
      await tapThenLook(tester, 'Start the chip-in');

      expect(find.byType(ChipInScreen), findsOneWidget);
      expect(find.text('Jordan’s organising · example.com'), findsOneWidget);
      expect(find.text('Someone has just started one. Here it is.'), findsOne);
    });

    testWidgets('slides in from the right, and slides away from the chip-in '
        'once started (Caleb, Dec 24)', (tester) async {
      await pumpChipIn(tester, ChipInWorld());
      Offset at(Type screen) => tester.getTopLeft(find.byType(screen));
      Future<void> midway() async {
        await tester.pump();
        await tester.pump();
        await tester.pump(AppDurations.durationBase ~/ 4);
      }

      await tester.tap(find.text('Start a chip-in'));
      await midway();
      expect(at(ChipInFormScreen).dx, greaterThan(0));
      expect(at(ChipInFormScreen).dy, 0);
      await tester.pumpAndSettle();
      expect(at(ChipInFormScreen), Offset.zero);

      await tester.enterText(field('The gift'), 'Stand mixer');
      await tester.enterText(field('Target'), '220');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start the chip-in'));
      await midway();
      expect(at(ChipInFormScreen).dx, greaterThan(0));
      expect(at(ChipInFormScreen).dy, 0);
      // Behind it already, drifting back as any page underneath does, not
      // sliding in from the right as the form slides out.
      expect(at(ChipInScreen).dx, inInclusiveRange(-390 / 2, 0));
      expect(at(ChipInScreen).dy, 0);
      await tester.pumpAndSettle();
      expect(find.byType(ChipInFormScreen), findsNothing);

      // Back still slides the chip-in out.
      await tester.tap(find.text('Priya’s birthday'));
      await midway();
      expect(at(ChipInScreen).dx, greaterThan(0));
    });

    testWidgets('Cancel closes it with nothing started', (tester) async {
      final world = ChipInWorld();
      await pumpChipIn(tester, world);
      await tapText(tester, 'Start a chip-in');
      await tapText(tester, 'Cancel');
      expect(world.chipIns.calls, isEmpty);
      expect(find.text('Start a chip-in'), findsOneWidget);
    });
  });

  group('the chip-in (Builds 3, Done when 2)', () {
    testWidgets('reads as V2BdayChipIn', (tester) async {
      await pumpChipIn(tester, ChipInWorld.priya(), at: chipInPath);
      for (final words in [
        'Stand mixer',
        'Jordan’s organising · example.com',
        // The amount and its line, on one line (Caleb, Dec 18).
        '\$140 of \$220 · \$80 to go',
        'WHO’S IN · 5',
        'Jordan',
        'Sam',
        'Marcus',
        'Dana',
        'Tess',
        'Priya can’t see this. Rounds never moves the money.',
        'Chip in',
      ]) {
        expect(find.text(words), findsOneWidget, reason: words);
      }
      expect(find.text('\$40'), findsOneWidget);
      expect(find.text('\$30'), findsNWidgets(2));
      expect(find.text('\$20'), findsNWidgets(2));
      // Only the organiser has the pencil.
      expect(find.byType(AppIconButton), findsNothing);
    });

    testWidgets('the organiser\'s line opens the gift\'s link (Decided 8)', (
      tester,
    ) async {
      final world = ChipInWorld.priya();
      await pumpChipIn(tester, world, at: chipInPath);
      await tester.tap(find.text('Jordan’s organising · example.com'));
      await tester.pumpAndSettle();
      expect(world.links.opened, [
        Uri.parse('https://example.com/stand-mixer'),
      ]);
    });

    testWidgets('a cancelled chip-in gets the way back', (tester) async {
      await pumpChipIn(tester, ChipInWorld(), at: chipInPath);
      expect(find.text('This chip-in isn’t open'), findsOneWidget);
    });
  });

  group('chipping in (Builds 4, Done when 2)', () {
    testWidgets('the sheet reads as V2BdayChipInPay and the pay links open '
        'with the amount', (tester) async {
      final world = ChipInWorld.priya();
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      expect(find.text('Chip in for the stand mixer'), findsOneWidget);
      expect(find.text('Pay Jordan, then mark it paid.'), findsOneWidget);
      expect(find.text('Copy Jordan’s Zelle'), findsOneWidget);

      await tester.enterText(field('Your amount'), '30');
      await tester.pumpAndSettle();
      expect(find.text('Opens Venmo with \$30.00 filled in'), findsOneWidget);
      expect(
        find.text('Opens Cash App with \$30.00 filled in'),
        findsOneWidget,
      );
      await tapText(tester, 'Pay with Venmo');
      await tapText(tester, 'Pay with Cash App');
      expect(world.links.opened, [
        jordanPayLinks.venmoPayLink(3000, 'Gift chip-in'),
        jordanPayLinks.cashAppPayLink(3000),
      ]);
      // Paying isn't marking: nothing counts yet.
      expect(world.chipIns.calls, isEmpty);
    });

    testWidgets('Mark as paid plays Motion 6, then the chip-in fills '
        '(Motion 33)', (tester) async {
      final world = ChipInWorld.priya();
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      await tester.enterText(field('Your amount'), '30');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tapText(tester, 'Mark as paid');
      expect(world.chipIns.calls, ['chipIn $priyaChipInId 3000']);
      expect(find.text('You’re in for \$30.'), findsOneWidget);
      // Behind the sheet nothing has moved yet.
      expect(
        find.text('\$140 of \$220 · \$80 to go', skipOffstage: false),
        findsOneWidget,
      );

      await tapText(tester, 'Done');
      expect(find.text('\$170 of \$220 · \$50 to go'), findsOneWidget);
      expect(find.text('WHO’S IN · 6'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Change your part'), findsOneWidget);
    });

    testWidgets('the total counts only what is marked paid', (tester) async {
      final world = ChipInWorld.priya();
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      await tester.enterText(field('Your amount'), '45');
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(195, 60));
      await tester.pumpAndSettle();
      expect(find.text('\$140 of \$220 · \$80 to go'), findsOneWidget);
      expect(world.chipIns.calls, isEmpty);
    });

    testWidgets('Undo puts it back', (tester) async {
      final world = ChipInWorld.priya();
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      await tester.enterText(field('Your amount'), '30');
      await tapText(tester, 'Mark as paid');
      await tapText(tester, 'Undo');
      expect(world.chipIns.calls, [
        'chipIn $priyaChipInId 3000',
        'undo $priyaChipInId',
      ]);
      expect(find.text('Mark as paid'), findsOneWidget);
    });

    testWidgets('once in, you can change your part or take it back', (
      tester,
    ) async {
      final world = ChipInWorld.priya(me: BdayPeople.sam);
      await pumpChipIn(tester, world, at: chipInPath);
      expect(find.text('You'), findsOneWidget);
      await tapText(tester, 'Change your part');
      expect(
        find.text('You’re in for \$30. Change it or take it back.'),
        findsOneWidget,
      );
      expect(find.text('\$30.00'), findsOneWidget);
      await tapText(tester, 'Take back your \$30');
      expect(world.chipIns.calls, ['undo $priyaChipInId']);
      expect(find.text('WHO’S IN · 4'), findsOneWidget);
    });

    testWidgets('a write that fails says so, with Retry', (tester) async {
      final world = ChipInWorld.priya();
      world.chipIns.failure = const ChipInFailure(ChipInProblem.unreachable);
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      await tester.enterText(field('Your amount'), '30');
      await tapText(tester, 'Mark as paid');
      expect(
        find.text(
          'Couldn’t reach Rounds. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Mark as paid'), findsOneWidget);
    });

    testWidgets('with no pay links the line says so and Mark as paid still '
        'works (Decided 4)', (tester) async {
      final world = ChipInWorld();
      world.chipIns.chipIns[BdayPeople.priyaPlan] = _withLinks(priyaChipIn());
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      expect(
        find.text('Jordan hasn’t added a way to be paid yet.'),
        findsOneWidget,
      );
      await tester.enterText(field('Your amount'), '10');
      await tapText(tester, 'Mark as paid');
      expect(world.chipIns.calls, ['chipIn $priyaChipInId 1000']);
    });

    testWidgets('offline, the ways and Mark as paid are off', (tester) async {
      final world = ChipInWorld(
        online: false,
        chipIns: FakeChipInRepository.priya(),
      );
      await pumpChipIn(tester, world, at: chipInPath);
      await tapText(tester, 'Chip in');
      await tester.enterText(field('Your amount'), '10');
      await tester.pumpAndSettle();
      final mark = find.widgetWithText(AppButton, 'Mark as paid');
      expect(tester.widget<AppButton>(mark).onPressed, isNull);
    });
  });

  group('the organiser (Builds 5, Decided 4 and 6)', () {
    testWidgets('chips in with no pay links to use', (tester) async {
      final world = ChipInWorld.priya(me: BdayPeople.jordan);
      await pumpChipIn(tester, world, at: chipInPath);
      expect(find.text('You’re organising · example.com'), findsOneWidget);
      await tapText(tester, 'Change your part');
      expect(find.text('Pay with Venmo'), findsNothing);
      await tester.enterText(field('Your amount'), '50');
      await tapText(tester, 'Mark as paid');
      expect(world.chipIns.calls, ['chipIn $priyaChipInId 5000']);
    });

    testWidgets('with no pay links is asked to add them', (tester) async {
      final world = ChipInWorld.priya(me: BdayPeople.jordan);
      world.chipIns.chipIns[BdayPeople.priyaPlan] = _withLinks(
        priyaChipIn(me: BdayPeople.jordan),
      );
      await pumpChipIn(tester, world, at: chipInPath);
      expect(
        find.text('Add your pay links so friends can pay you.'),
        findsOneWidget,
      );
      await tapText(tester, 'Add your pay links so friends can pay you.');
      expect(find.byType(ChipInScreen), findsNothing);
    });

    testWidgets('changes the gift, link and target; it can\'t be cancelled '
        'once friends are in', (tester) async {
      final world = ChipInWorld.priya(me: BdayPeople.jordan);
      await pumpChipIn(tester, world, at: chipInPath);
      await tester.tap(find.byType(AppIconButton));
      await tester.pumpAndSettle();
      expect(find.text('Change the chip-in'), findsOneWidget);
      expect(find.text('Stand mixer'), findsWidgets);
      expect(find.text('\$220.00'), findsOneWidget);
      expect(
        find.text('Friends have chipped in, so it can’t be cancelled now.'),
        findsOneWidget,
      );
      await tester.enterText(field('Target'), '250');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tapText(tester, 'Save');
      expect(world.chipIns.calls, [
        'change $priyaChipInId Stand mixer https://example.com/stand-mixer '
            '25000',
      ]);
      expect(find.text('\$140 of \$250 · \$110 to go'), findsOneWidget);
    });

    testWidgets('cancels it while nobody else is in, and the plan reads '
        'Start a chip-in again', (tester) async {
      final world = ChipInWorld(me: BdayPeople.jordan);
      world.chipIns.chipIns[BdayPeople.priyaPlan] = priyaChipIn(
        me: BdayPeople.jordan,
        shares: [priyaChipInShares.first],
      );
      await pumpChipIn(tester, world, at: chipInPath);
      await tester.tap(find.byType(AppIconButton));
      await tester.pumpAndSettle();
      await tapText(tester, 'Cancel the chip-in');
      // Asked first.
      expect(find.text('Cancel the chip-in?'), findsOneWidget);
      await tapThenLook(tester, 'Cancel the chip-in');
      expect(world.chipIns.calls, ['cancel $priyaChipInId']);
      expect(find.byType(ChipInScreen), findsNothing);
      expect(find.text('Start a chip-in'), findsOneWidget);
      expect(find.text('Chip-in cancelled'), findsOneWidget);
    });
  });

  group('words', () {
    test('a gift reads small after "the", but a name keeps its capitals', () {
      expect(giftInSentence('Stand mixer'), 'stand mixer');
      expect(giftInSentence('iPad'), 'iPad');
      expect(giftInSentence('LEGO set'), 'LEGO set');
      expect(giftInSentence('X'), 'X');
    });

    test('a link typed without https opens with it; none is no link', () {
      expect(
        chipInLinkOf(priyaChipIn()),
        Uri.parse('https://example.com/stand-mixer'),
      );
      expect(chipInLinkOf(priyaChipIn(link: null)), isNull);
    });

    test('only a web link opens, by the wish links’ rule', () {
      for (final (typed, opens) in [
        ('example.com/mixer', 'https://example.com/mixer'),
        ('https://example.com/mixer', 'https://example.com/mixer'),
        ('http://example.com/mixer', 'http://example.com/mixer'),
        ('HTTPS://example.com/mixer', 'https://example.com/mixer'),
      ]) {
        expect(
          chipInLinkOf(priyaChipIn(link: typed)),
          Uri.parse(opens),
          reason: typed,
        );
      }
      for (final typed in [
        'sms://5551234?body=hi',
        'shop://example.com/mixer',
        'tel:5551234',
        'mailto:sam@example.com',
        'javascript://example.com/%0aalert(1)',
        'file:///etc/hosts',
        'https://',
        'the red one',
        'https://example.com/\u202Emixer',
      ]) {
        final chipIn = priyaChipIn(link: typed);
        expect(chipInLinkOf(chipIn), isNull, reason: typed);
      }
    });
  });

  test('nothing about the chip-in touches money (Done when 4)', () {
    final dir = Directory('lib/features/birthday/chip_in');
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      final text = file.readAsStringSync();
      for (final money in [
        'money_repository',
        'moneyRepositoryProvider',
        'expense_shares',
        "'expenses'",
        'markPaidProvider',
        'balance_side',
        'balanceItemsProvider',
      ]) {
        expect(text.contains(money), isFalse, reason: '${file.path}: $money');
      }
    }
  });
}

/// [chipIn] with the organiser's pay links gone.
ChipIn _withLinks(ChipIn chipIn) => ChipIn(
  id: chipIn.id,
  planId: chipIn.planId,
  organiserId: chipIn.organiserId,
  organiserName: chipIn.organiserName,
  gift: chipIn.gift,
  link: chipIn.link,
  targetCents: chipIn.targetCents,
  shares: chipIn.shares,
  youOrganise: chipIn.youOrganise,
  yourCents: chipIn.yourCents,
);
