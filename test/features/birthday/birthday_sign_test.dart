// Sign the group card (bday-1, Part C; Done when 4): V2BdayCard and
// V2BdayCardSigned, Motion 34, the 200-character note, and Edit until the
// card goes out and not after.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_repository.dart';
import 'package:rounds/features/birthday/notes/birthday_note_tile.dart';
import 'package:rounds/features/birthday/sign/birthday_sign_route.dart';
import 'package:rounds/features/birthday/sign/note_landing.dart';
import 'package:rounds/features/birthday/sign/sign_button.dart';
import 'package:rounds/features/birthday/sign/signed_row.dart';
import 'package:rounds/l10n/generated/app_localizations_en.dart';

import '../../support/fake_birthday_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_online_status.dart';
import 'sign_kit.dart';

final strings = AppLocalizationsEn();

Finder get field => find.byType(TextField);

Finder get signButton =>
    find.widgetWithText(AppButton, strings.birthdaySignCard);

AppButton button(WidgetTester tester) => tester.widget<AppButton>(signButton);

Finder get edit => find.widgetWithText(AppButton, strings.birthdaySignEdit);

/// Types [words] and presses Sign the card, then lets Motion 34 play out.
Future<void> signWith(WidgetTester tester, String words) async {
  await tester.enterText(field, words);
  await tester.pump();
  await tester.tap(signButton);
  await tester.pumpAndSettle();
}

void main() {
  group('before you sign (V2BdayCard)', () {
    testWidgets('shows the title, when Priya opens it, the field and '
        'everyone’s notes so far', (tester) async {
      await pumpSign(tester, birthdays: unsignedFake(beforeTheDay));

      expect(find.text(strings.birthdaySignTitle('Priya')), findsOneWidget);
      expect(
        find.text('Priya opens it on the day, Dec 15, and not before.'),
        findsOneWidget,
      );
      expect(find.text(strings.birthdaySignField), findsWidgets);
      expect(find.text('SIGNED SO FAR · 4'), findsOneWidget);
      expect(find.byType(BirthdayNoteTile), findsNWidgets(4));
      expect(find.text('Jordan'), findsOneWidget);
      expect(find.byType(SignedRow), findsNothing);
      // Back reads the plan's title, as the board draws it.
      expect(find.text(strings.birthdayPlanTitle('Priya')), findsOneWidget);
    });

    testWidgets('Sign the card waits for words', (tester) async {
      await pumpSign(tester, birthdays: unsignedFake(beforeTheDay));
      expect(button(tester).onPressed, isNull);

      await tester.enterText(field, '   ');
      await tester.pump();
      expect(button(tester).onPressed, isNull);

      await tester.enterText(field, 'Happy birthday!');
      await tester.pump();
      expect(button(tester).onPressed, isNotNull);
    });

    testWidgets('holds 200 characters and no more', (tester) async {
      await pumpSign(tester, birthdays: unsignedFake(beforeTheDay));
      await tester.enterText(field, 'a' * 250);
      await tester.pump();
      final typed = tester.widget<TextField>(field).controller!.text;
      expect(typed.runes.length, fakeBirthdayNoteMaxLength);
    });

    testWidgets('counts to the limit app_config gives, emoji as one each', (
      tester,
    ) async {
      await pumpSign(tester, birthdays: unsignedFake(beforeTheDay));
      await tester.enterText(field, '🎂' * 210);
      await tester.pump();
      final typed = tester.widget<TextField>(field).controller!.text;
      expect(typed.runes.length, 200);
    });

    testWidgets('needs a connection', (tester) async {
      final online = FakeOnlineStatus(online: false);
      await pumpSign(
        tester,
        birthdays: unsignedFake(beforeTheDay),
        online: online,
      );
      await tester.enterText(field, 'Happy birthday!');
      await tester.pump();
      expect(button(tester).onPressed, isNull);
    });
  });

  group('signing (Motion 34)', () {
    testWidgets('sends your note, and the page turns into V2BdayCardSigned', (
      tester,
    ) async {
      final fake = unsignedFake(beforeTheDay);
      await pumpSign(tester, birthdays: fake);
      await signWith(tester, '  $calebWords ');

      expect(fake.signs, [(planId: BdayPeople.priyaPlan, words: calebWords)]);
      expect(find.byType(SignedRow), findsOneWidget);
      expect(find.text(strings.birthdaySignYouSigned), findsOneWidget);
      expect(
        find.text('You can change it until the card goes out on Dec 15.'),
        findsOneWidget,
      );
      expect(edit, findsOneWidget);
      expect(find.text('SIGNED SO FAR · 5 OF 7'), findsOneWidget);
      expect(find.byType(BirthdayNoteTile), findsNWidgets(5));
      expect(find.text(strings.birthdaySignYou), findsOneWidget);
      expect(find.text(calebWords), findsOneWidget);
      expect(
        find.text(
          'Still to sign: Alex and Tess. Rounds reminds them the day before.',
        ),
        findsOneWidget,
      );
      expect(field, findsNothing);
      // The button stays, greyed: Signed.
      final signed = tester.widget<AppButton>(
        find.widgetWithText(AppButton, strings.birthdaySignSigned),
      );
      expect(signed.onPressed, isNull);
    });

    testWidgets('your note drops in and settles into its tilt, and its '
        'words never change size', (tester) async {
      await pumpSign(tester, birthdays: unsignedFake(beforeTheDay));
      await tester.enterText(field, calebWords);
      await tester.pump();
      await tester.tap(signButton);
      await tester.pump();
      await tester.pump();

      final landing = find.byWidgetPredicate(
        (widget) => widget is NoteLanding && widget.lands,
      );
      expect(landing, findsOneWidget);
      final words = find.descendant(
        of: landing,
        matching: find.text(calebWords),
      );
      final size = tester.getSize(words);
      // Part way: above where it lands.
      await tester.pump(const Duration(milliseconds: 300));
      final partWay = tester.getCenter(words).dy;
      expect(tester.getSize(words), size);
      await tester.pumpAndSettle();
      expect(tester.getCenter(words).dy, greaterThan(partWay));
      expect(tester.getSize(words), size);
    });

    testWidgets('with Reduce Motion the note only fades in where it sits', (
      tester,
    ) async {
      await pumpSign(
        tester,
        birthdays: unsignedFake(beforeTheDay),
        reduceMotion: true,
      );
      await tester.enterText(field, calebWords);
      await tester.pump();
      await tester.tap(signButton);
      await tester.pump();
      await tester.pump();
      final words = find.descendant(
        of: find.byType(NoteLanding),
        matching: find.text(calebWords),
      );
      // Measured from Jordan's note, above it in the same column, as the
      // notes as a whole follow the field's room.
      final jordan = find.text(priyaNotesSoFar.first.words);
      double below() =>
          tester.getCenter(words).dy - tester.getCenter(jordan).dy;
      final start = below();
      await tester.pump(const Duration(milliseconds: 100));
      expect(below(), start);
      await tester.pumpAndSettle();
      expect(below(), start);
    });

    testWidgets('one press sends once, even pressed twice on its way', (
      tester,
    ) async {
      final fake = unsignedFake(beforeTheDay)..hold = Completer<void>();
      await pumpSign(tester, birthdays: fake);
      await tester.enterText(field, calebWords);
      await tester.pump();
      await tester.tap(signButton);
      await tester.pump();
      expect(
        tester.widget<SignButton>(find.byType(SignButton)).face,
        SignButtonFace.sending,
      );
      await tester.tap(signButton, warnIfMissed: false);
      fake.hold!.complete();
      await tester.pumpAndSettle();
      expect(fake.signs, hasLength(1));
    });

    testWidgets('a note that doesn’t go through says so, keeps your words '
        'and tries again', (tester) async {
      final fake = unsignedFake(beforeTheDay)
        ..failure = const BirthdayFailure(BirthdayProblem.unreachable);
      await pumpSign(tester, birthdays: fake);
      await signWith(tester, calebWords);

      expect(find.text(strings.birthdaySignFailed), findsOneWidget);
      expect(find.byType(SignedRow), findsNothing);
      expect(find.text(calebWords), findsOneWidget);

      fake.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(fake.signs, hasLength(2));
      expect(find.byType(SignedRow), findsOneWidget);
    });

    testWidgets('a friend who hasn’t signed may add a late note on the day', (
      tester,
    ) async {
      final onTheDay = decNoon(15);
      final fake = unsignedFake(onTheDay);
      fake.plans[BdayPeople.priyaPlan] = priyaPlan(sentAt: decNoon(15));
      await pumpSign(tester, birthdays: fake, now: onTheDay);
      await signWith(tester, calebWords);

      expect(fake.signs, hasLength(1));
      expect(find.text(strings.birthdaySignWentOut), findsOneWidget);
      expect(edit, findsNothing);
      // The day before on, nobody is reminded any more.
      expect(find.text('Still to sign: Alex and Tess.'), findsOneWidget);
    });
  });

  group('signed (V2BdayCardSigned)', () {
    testWidgets('opened again: no button, your note says You', (tester) async {
      await pumpSign(tester, birthdays: signedFake(beforeTheDay));
      expect(find.byType(SignedRow), findsOneWidget);
      expect(find.text('SIGNED SO FAR · 5 OF 7'), findsOneWidget);
      expect(
        tester.widget<SignButton>(find.byType(SignButton)).face,
        SignButtonFace.none,
      );
      expect(signButton, findsNothing);
      expect(find.bySemanticsLabel('You: $calebWords'), findsOneWidget);
    });

    testWidgets('Edit brings your note back and changes it until the card '
        'goes out', (tester) async {
      final fake = signedFake(beforeTheDay);
      await pumpSign(tester, birthdays: fake);
      await tester.tap(edit);
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(field).controller!.text, calebWords);
      // Unchanged, there is nothing to send.
      expect(button(tester).onPressed, isNull);

      await signWith(tester, 'Drinks on me, P.');
      expect(fake.signs.single.words, 'Drinks on me, P.');
      expect(find.byType(SignedRow), findsOneWidget);
      expect(find.text('Drinks on me, P.'), findsOneWidget);
      expect(find.text('SIGNED SO FAR · 5 OF 7'), findsOneWidget);
      expect(find.byType(BirthdayNoteTile), findsNWidgets(5));
    });

    testWidgets('a signed note can’t be emptied', (tester) async {
      await pumpSign(tester, birthdays: signedFake(beforeTheDay));
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.enterText(field, '  ');
      await tester.pump();
      expect(button(tester).onPressed, isNull);
    });

    testWidgets('once the card has gone out there is no Edit', (tester) async {
      final onTheDay = decNoon(15);
      final fake = signedFake(onTheDay);
      await pumpSign(tester, birthdays: fake, now: onTheDay);
      expect(edit, findsNothing);
      expect(find.text(strings.birthdaySignWentOut), findsOneWidget);
    });

    testWidgets('an edit that reaches the server after the card went out '
        'says so', (tester) async {
      final fake = signedFake(beforeTheDay)
        ..failure = const BirthdayFailure(BirthdayProblem.sent);
      await pumpSign(tester, birthdays: fake);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      await tester.enterText(field, 'Too late?');
      await tester.pump();
      await tester.tap(signButton);
      // The toast comes in, then goes again by itself.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text(strings.birthdaySignTooLate), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(SignedRow), findsOneWidget);
    });

    testWidgets('names everyone still to sign, in name order', (tester) async {
      final fake = signedFake(beforeTheDay);
      fake.notesOf[BdayPeople.priyaPlan]!.removeWhere(
        (note) => note.authorId == BdayPeople.dana,
      );
      await pumpSign(tester, birthdays: fake);
      expect(
        find.text(
          'Still to sign: Alex, Dana and Tess. Rounds reminds them the day '
          'before.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('with everyone signed there is no Still to sign', (
      tester,
    ) async {
      final fake = signedFake(beforeTheDay);
      fake.notesOf[BdayPeople.priyaPlan]!.addAll([
        priyaCardNotes.firstWhere((n) => n.authorId == BdayPeople.alex),
        priyaCardNotes.firstWhere((n) => n.authorId == BdayPeople.tess),
      ]);
      await pumpSign(tester, birthdays: fake);
      expect(find.textContaining('Still to sign'), findsNothing);
    });
  });

  group('the page', () {
    testWidgets('Back returns to the plan', (tester) async {
      await pumpSign(tester, birthdays: unsignedFake(beforeTheDay));
      await tester.tap(find.text(strings.birthdayPlanTitle('Priya')));
      await tester.pumpAndSettle();
      expect(find.text(planPageMarker), findsOneWidget);
    });

    testWidgets('a plan you can’t read has the way back', (tester) async {
      // Priya opening her own plan, as the server refuses it.
      final fake = FakeBirthdayRepository.priya(caller: () => BdayPeople.priya);
      await pumpSign(tester, birthdays: fake);
      expect(find.text(strings.birthdaySignNotFoundTitle), findsOneWidget);
    });

    testWidgets('a read that fails offers Try again', (tester) async {
      final fake = unsignedFake(beforeTheDay)
        ..readFailure = const BirthdayFailure(BirthdayProblem.unreachable);
      await pumpSign(tester, birthdays: fake);
      expect(find.text(strings.birthdaySignLoadFailedTitle), findsOneWidget);
      fake.readFailure = null;
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(find.text(strings.birthdaySignTitle('Priya')), findsOneWidget);
    });

    for (final (state, fake) in [
      ('before you sign', unsignedFake),
      ('signed', signedFake),
    ]) {
      testWidgets('$state holds at the largest text size on a small phone', (
        tester,
      ) async {
        await pumpSign(
          tester,
          birthdays: fake(beforeTheDay),
          width: 320,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    test('the tab a plan is in', () {
      expect(
        birthdayTabRoot(AppRoutes.birthdaySign(AppRoutes.home, 'p')),
        AppRoutes.home,
      );
      expect(
        birthdayTabRoot(AppRoutes.birthdaySign(AppRoutes.crew, 'p')),
        AppRoutes.crew,
      );
    });
  });
}
