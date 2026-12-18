// bday-1, Part D: the card (Done when 9 and 10, on the fake): the envelope
// as V2BdayEnvelope draws it, Later, Open it and Motion 49, the card as
// V2BdayCardOpen and V2BdayCardThanks draw it, Reduce Motion, the
// smallest phone at the largest text size, and what a screen reader hears.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/birthday_failure.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/card/birthday_card_page.dart';
import 'package:rounds/features/birthday/card/card_arrival.dart';
import 'package:rounds/features/birthday/card/envelope_drawing.dart';
import 'package:rounds/features/birthday/card/envelope_window.dart';
import 'package:rounds/features/birthday/notes/birthday_note_tile.dart';

import '../../../support/app_harness.dart' show largestTextScale, smallestPhone;
import '../../../support/fake_birthday_repository.dart';
import 'card_kit.dart';

FakeBirthdayRepository priyas() =>
    FakeBirthdayRepository.priya(caller: () => BdayPeople.priya);

/// Opens Priya's card over the plain screen, not waiting for it to close.
Future<void> Function() opening(
  WidgetTester tester, {
  bool fromWindow = false,
  ({int at, int of})? place,
  String planId = BdayPeople.priyaPlan,
}) {
  var closed = false;
  unawaited(
    const BirthdayCardOpener()
        .open(underCard(tester), planId, fromWindow: fromWindow, place: place)
        .then((_) => closed = true),
  );
  return () async {
    await tester.pump();
    expect(closed, isTrue, reason: 'open() completes once it has closed');
  };
}

/// The card's own scroll view.
Finder get cardScroll => find
    .descendant(
      of: find.byType(BirthdayCardPage),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> openIt(WidgetTester tester) async {
  await tester.tap(find.text(words.birthdayEnvelopeOpen));
  await tester.pumpAndSettle();
}

void main() {
  group('the envelope (V2BdayEnvelope)', () {
    testWidgets('rises over the app with the day, the greeting and who '
        'signed', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pumpAndSettle();

      expect(find.text('TUESDAY, DEC 15'), findsOneWidget);
      expect(find.text('Happy birthday, Priya'), findsOneWidget);
      // The deck lays its window out twice, once unseen to size it.
      expect(find.text('A card from The Usuals').hitTestable(), findsOneWidget);
      expect(
        find.text('Seven friends signed it for you.').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Open it'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);
      expect(find.byType(BirthdayCardPage), findsNothing);
    });

    testWidgets('Later drops it and leaves the card unopened', (tester) async {
      final birthdays = priyas();
      await pumpUnderCard(tester, birthdays: birthdays);
      final closed = opening(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(find.byType(EnvelopeWindow), findsNothing);
      expect(birthdays.opened, isEmpty);
      await closed();
    });

    testWidgets('with two cards today the second says 2 of 2 over its '
        'greeting, the date under it (Decided 11)', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester, place: (at: 2, of: 2));
      await tester.pumpAndSettle();

      expect(find.text('2 OF 2'), findsOneWidget);
      expect(find.text('TUESDAY, DEC 15'), findsNothing);
      expect(find.text('Tuesday, Dec 15'), findsOneWidget);
    });

    testWidgets('opened from Home or the profile it shows no place', (
      tester,
    ) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester, fromWindow: true, place: (at: 1, of: 2));
      await tester.pumpAndSettle();

      expect(find.text('1 OF 2'), findsNothing);
      expect(find.text('TUESDAY, DEC 15'), findsOneWidget);
    });

    testWidgets('a card that is none of hers, or cards that can\'t be read, '
        'show nothing', (tester) async {
      final birthdays = priyas();
      await pumpUnderCard(tester, birthdays: birthdays);
      final closed = opening(tester, planId: 'someone-elses');
      await tester.pumpAndSettle();
      expect(find.byType(EnvelopeWindow), findsNothing);
      await closed();

      birthdays.readFailure = const BirthdayFailure(
        BirthdayProblem.unreachable,
      );
      final failed = opening(tester);
      await tester.pumpAndSettle();
      expect(find.byType(EnvelopeWindow), findsNothing);
      await failed();
    });

    testWidgets('without her name the greeting is Happy birthday', (
      tester,
    ) async {
      await pumpUnderCard(tester, birthdays: priyas(), profile: null);
      opening(tester);
      await tester.pumpAndSettle();

      expect(find.text('Happy birthday'), findsOneWidget);
      expect(
        find.bySemanticsLabel('A sealed envelope from The Usuals'),
        findsWidgets,
      );
    });

    testWidgets('a screen reader hears a dialog named for the card, and the '
        'picture as one image (Builds 23)', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pumpAndSettle();

      expect(namesRoute(tester, 'A card from The Usuals'), isTrue);
      expect(
        find.bySemanticsLabel(
          'A sealed envelope from The Usuals, addressed to Priya',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('the card (V2BdayCardOpen, V2BdayCardThanks)', () {
    testWidgets('Open it tells the server once and shows every note, '
        'oldest first, then the end and Say thanks', (tester) async {
      final birthdays = priyas();
      await pumpUnderCard(tester, birthdays: birthdays);
      opening(tester);
      await tester.pumpAndSettle();

      await openIt(tester);

      expect(birthdays.opened, [BdayPeople.priyaPlan]);
      expect(find.byType(EnvelopeWindow), findsNothing);
      expect(find.text('The Usuals signed a card for you.'), findsOneWidget);
      final tiles = tester
          .widgetList<BirthdayNoteTile>(
            find.byType(BirthdayNoteTile, skipOffstage: false),
          )
          .map((tile) => tile.note)
          .toList();
      expect(tiles, priyaCardNotes);
      await tester.scrollUntilVisible(
        find.text(words.birthdayCardSayThanks),
        200,
        scrollable: cardScroll,
      );
      expect(
        find.text('That’s everyone. The card stays on your profile.'),
        findsOneWidget,
      );
    });

    testWidgets('the greeting is the display style, her name on its own '
        'line', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pumpAndSettle();
      await openIt(tester);

      final greeting = tester.widget<RichText>(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText() == 'Happy birthday,\nPriya',
        ),
      );
      final style = (greeting.text as TextSpan).children!.single.style;
      expect(style?.fontFamily, AppTextStyles.display.fontFamily);
      expect(style?.fontSize, AppTextStyles.display.fontSize);
    });

    testWidgets('a card already opened isn\'t told again', (tester) async {
      final birthdays = priyas();
      birthdays.today[BdayPeople.priya] = [
        priyaCard(openedAt: DateTime.utc(2026, 12, 15, 15)),
      ];
      await pumpUnderCard(tester, birthdays: birthdays);
      opening(tester);
      await tester.pumpAndSettle();
      await openIt(tester);

      expect(birthdays.opened, isEmpty);
    });

    testWidgets('a card from another day, from her profile, ends without '
        'Say thanks', (tester) async {
      final birthdays = priyas();
      birthdays.today[BdayPeople.priya] = [];
      await pumpUnderCard(tester, birthdays: birthdays);
      opening(tester, fromWindow: true);
      await tester.pumpAndSettle();
      await openIt(tester);

      await tester.scrollUntilVisible(
        find.text('That’s everyone. The card stays on your profile.'),
        200,
        scrollable: cardScroll,
      );
      expect(find.text(words.birthdayCardSayThanks), findsNothing);
    });

    testWidgets('the X closes it back to the screen it opened over', (
      tester,
    ) async {
      await pumpUnderCard(tester, birthdays: priyas());
      final closed = opening(tester);
      await tester.pumpAndSettle();
      await openIt(tester);

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(BirthdayCardPage), findsNothing);
      expect(find.byType(UnderCard), findsOneWidget);
      await closed();
    });

    testWidgets('a screen reader hears each note as its author and words, '
        'and no confetti (Builds 23)', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pumpAndSettle();
      await openIt(tester);

      expect(
        find.bySemanticsLabel('Jordan: Happy birthday, P. Cake’s on us.'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Messages'), findsOneWidget);
      expect(find.bySemanticsLabel('Happy birthday, Priya'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('Motion 49', () {
    testWidgets('the envelope wobbles once a beat after it rises, a turn of '
        'tilt-lg each way, then stays still', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pump();
      await tester.pump();
      double turn() => tester
          .widget<EnvelopeDrawing>(find.byType(EnvelopeDrawing).last)
          .wobble;

      var most = 0.0;
      var least = 0.0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final now = turn();
        if (now > most) most = now;
        if (now < least) least = now;
      }
      expect(least, closeTo(-1, 0.05));
      expect(most, closeTo(1, 0.05));
      await tester.pumpAndSettle();
      expect(turn(), 0);
    });

    testWidgets('after Open it the flap lifts, the card comes up as the '
        'window fades, and the notes land in turn', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(words.birthdayEnvelopeOpen));
      await tester.pump();

      await tester.pump(CardArrivesTiming.backFlapAt);
      final drawing = tester.widget<EnvelopeDrawing>(
        find.byType(EnvelopeDrawing).last,
      );
      expect(drawing.flap, 1);
      expect(drawing.sealGone, 1);
      expect(find.byType(BirthdayCardPage), findsOneWidget);

      final arrival = CardArrival(noteCount: 7, moves: true);
      expect(
        arrival.run,
        CardArrivesTiming.notesAt +
            CardArrivesTiming.noteGap * 6 +
            CardArrivesTiming.step,
      );
      await tester.pump(arrival.run - CardArrivesTiming.backFlapAt);
      await tester.pump();
      expect(find.byType(EnvelopeWindow), findsNothing);
    });

    testWidgets('text never changes size in it', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas());
      opening(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(words.birthdayEnvelopeOpen));
      await tester.pump();
      await tester.pump(CardArrivesTiming.confettiAt);
      final greeting = find.text('The Usuals signed a card for you.');
      final during = tester.getSize(greeting);
      await tester.pumpAndSettle();
      expect(tester.getSize(greeting), during);
    });

    testWidgets('with Reduce Motion nothing wobbles, and Open it crossfades '
        'to the card over duration-fast', (tester) async {
      await pumpUnderCard(tester, birthdays: priyas(), reduceMotion: true);
      opening(tester);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        final drawings = find.byType(EnvelopeDrawing);
        if (drawings.evaluate().isNotEmpty) {
          expect(tester.widget<EnvelopeDrawing>(drawings.last).wobble, 0);
        }
      }
      await tester.tap(find.text(words.birthdayEnvelopeOpen));
      await tester.pump();
      await tester.pump(AppDurations.durationFast);
      await tester.pump();

      expect(find.byType(EnvelopeWindow), findsNothing);
      final sheet = tester.widget<BirthdayCardPage>(
        find.byType(BirthdayCardPage),
      );
      expect(sheet.steps?.confetti, 1);
      expect(sheet.steps?.note(6), 1);
    });
  });

  group('on the smallest phone at the largest text size (Done when 15)', () {
    testWidgets('nothing is cut off: the envelope and the card scroll', (
      tester,
    ) async {
      await pumpUnderCard(
        tester,
        birthdays: priyas(),
        phone: smallestPhone,
        textScale: largestTextScale,
      );
      opening(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text(words.birthdayEnvelopeOpen),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await openIt(tester);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text(words.birthdayCardSayThanks),
        200,
        scrollable: cardScroll,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
