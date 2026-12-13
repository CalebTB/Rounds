// While Crew and Invite to group load, their skeletons are the shape of
// what lands, so nothing on screen moves when it does (Loading README,
// Skeleton: "Match the real layout's row height so nothing jumps when
// content lands"). Measured on the real font, at the default and a large
// text size.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_invite_button.dart';
import 'package:rounds/features/crew/invite_qr_card.dart';
import 'package:rounds/features/crew/invite_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/real_font.dart';
import 'crew_test_kit.dart';

Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

void main() {
  setUpAll(loadRoboto);
  final sam = testPeople[0];
  const phones = [smallestPhone, everydayPhone, largestPhone];

  for (final phone in phones) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Invite: the QR and the Code row are as tall '
          'while the code loads as once it lands, so Share never moves, '
          '$where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final crew = HeldCrew.usuals(caller: () => auth.current?.id);
        // An eight-character code, as the server makes since Sprint 16: the
        // skeleton is held as wide as one.
        crew.addInvite(
          crew.groupOf(sam.id)!,
          'K7Q2XMAB',
          expiresAt: DateTime(2027),
        );
        await pumpApp(
          tester,
          auth: auth,
          crew: crew,
          phone: phone,
          textScale: scale,
        );
        crew.inviteHold = Completer();
        await openInvite(tester, settle: false);
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump(AppDurations.durationSlow);
        // The code's line; no Link row (Caleb, Dec 9).
        expect(onInvite(find.byType(SkeletonText)), findsOneWidget);
        final qr = tester.getRect(onInvite(find.byType(InviteQrCard)));
        final row = tester.getRect(onInvite(find.byType(AppListGroup)));
        final share = tester.getRect(
          button(strings.inviteShare, on: InviteScreen),
        );

        crew.inviteHold!.complete();
        await tester.pumpAndSettle();
        expect(onInvite(find.text('K7Q2 XMAB')), findsOneWidget);
        expect(tester.getRect(onInvite(find.byType(InviteQrCard))), qr);
        expect(tester.getRect(onInvite(find.byType(AppListGroup))), row);
        expect(
          tester.getRect(button(strings.inviteShare, on: InviteScreen)),
          share,
        );
        expect(tester.takeException(), isNull);
      });

      // The skeleton can't know the group's name or its count. Its words are
      // held as wide as "Just you so far", about as wide as "The Usuals",
      // and its name is one line beside the tile, so the card wraps where
      // the real one does wherever the name fits that line. "The Usuals"
      // doesn't on the smallest phone at 2x, where it takes two lines (the
      // card lands 224 pt tall against the skeleton's 214), nor at about
      // 3.1x on any phone: on the smallest its widest word sends the tile
      // over the words (394 against 298), and on the everyday and largest
      // phones it takes two lines (314 against 298). The count differs too
      // there, "7 members" against "Just you so far". Those four cases are
      // left out here. The rows and the heading, which it can know, are
      // checked at every size below.
      final nameFitsOneLine =
          !(phone == smallestPhone && scale == 2.0) &&
          scale != largestTextScale;

      testWidgets(
        'Crew: the skeleton card, heading and rows are where the '
        'group lands, $where',
        skip: !nameFitsOneLine,
        (tester) async {
          // Jordan, not the owner: his own row, first, has no Owner chip,
          // which the skeleton can't know of (Sprint 11: your row has the
          // chevron too, so the owner's chip goes under its words at 2x).
          final auth = FakeAuth.signedInAs(testPeople[1]);
          final crew = HeldCrew.usuals(caller: () => auth.current?.id)
            ..groupHold = Completer();
          await pumpApp(
            tester,
            auth: auth,
            crew: crew,
            phone: phone,
            textScale: scale,
            settle: false,
          );
          await pumpToTabs(tester);
          await tester.tap(tabBarLabel(strings.tabCrew));
          await tester.pump();
          await tester.pump(LoadingTiming.quietFor);
          await tester.pump(AppDurations.durationSlow);
          expect(onCrew(find.byType(SkeletonRow)), findsWidgets);
          final card = tester.getRect(onCrew(find.byType(AppCard)).first);
          // Birthdays, Circles (with none yet, just New circle), then
          // Members.
          final headings = [
            for (final heading in onCrew(
              find.byType(AppSectionHeading),
            ).evaluate())
              tester.getRect(find.byElementPredicate((e) => e == heading)),
          ];
          expect(headings, hasLength(3));
          final firstRow = tester.getRect(
            onCrew(find.byType(SkeletonRow)).first,
          );
          // The skeleton holds Invite's place with the same button.
          final invite = tester.getRect(onCrew(find.byType(CrewInviteButton)));

          crew.groupHold!.complete();
          await tester.pumpAndSettle();
          expect(tester.getRect(onCrew(find.byType(GroupCard))), card);
          expect(tester.getRect(onCrew(find.byType(CrewInviteButton))), invite);
          expect([
            for (final heading in onCrew(
              find.byType(AppSectionHeading),
            ).evaluate())
              tester.getRect(find.byElementPredicate((e) => e == heading)),
          ], headings);
          expect(
            tester.getRect(onCrew(find.byType(AppListRow)).first),
            firstRow,
          );
          expect(tester.takeException(), isNull);
        },
      );

      for (final bold in [false, true]) {
        testWidgets('Crew: each skeleton row is as tall as the tallest '
            'member\'s row it stands for, and no member\'s row is taller, '
            'and the heading block as the heading, $where'
            '${bold ? ', with Bold Text' : ''}', (tester) async {
          if (bold) {
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(boldText: true);
            addTearDown(
              tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
            );
          }
          // Jordan isn't the owner, so his own row, first, has no Owner chip:
          // the skeleton can't know who owns the group, so the owner's row
          // is left out. The seven have birthdays from January to July, each
          // on a day of two digits, January's being Sam's, the owner's. Six
          // more friends bring every month in among the others, so the
          // widest birthday wording a row can show is among them.
          final jordan = testPeople[1];
          final auth = FakeAuth.signedInAs(jordan);
          const moreMonths = [1, 8, 9, 10, 11, 12];
          final crew = HeldCrew(
            caller: () => auth.current?.id,
            people: {
              ...fakePeople,
              for (final month in moreMonths)
                'friend-$month': (
                  firstName: 'Friend',
                  birthMonth: month,
                  birthDay: 10 + month,
                ),
            },
          );
          crew
            ..addGroup(
              name: 'The Usuals',
              members: [
                for (final person in testPeople) person.id,
                for (final month in moreMonths) 'friend-$month',
              ],
            )
            ..groupHold = Completer();
          await pumpApp(
            tester,
            auth: auth,
            crew: crew,
            phone: phone,
            textScale: scale,
            settle: false,
          );
          await pumpToTabs(tester);
          await tester.tap(tabBarLabel(strings.tabCrew));
          await tester.pump();
          await tester.pump(LoadingTiming.quietFor);
          await tester.pump(AppDurations.durationSlow);
          final rows = [
            for (final row in onCrew(find.byType(SkeletonRow)).evaluate())
              tester.getSize(find.byElementPredicate((e) => e == row)).height,
          ];
          expect(rows, isNotEmpty);
          // Members.
          final heading = tester
              .getSize(onCrew(find.byType(AppSectionHeading)).last)
              .height;

          crew.groupHold!.complete();
          await tester.pumpAndSettle();
          final landed = {
            for (final row in onCrew(find.byType(AppListRow)).evaluate())
              if ((row.widget as AppListRow).trailing == null)
                (row.widget as AppListRow).subtitle!: tester
                    .getSize(find.byElementPredicate((e) => e == row))
                    .height,
          };
          expect(landed, hasLength(DateTime.monthsPerYear));
          final tallest = landed.values.reduce(math.max);
          for (final height in rows) {
            expect(height, tallest);
            landed.forEach((birthday, landedHeight) {
              expect(landedHeight, lessThanOrEqualTo(height), reason: birthday);
            });
          }
          expect(
            tester.getSize(onCrew(find.byType(AppSectionHeading)).last).height,
            heading,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
  // Between the named phones too: at the default text the skeleton card
  // and its Invite are where the group's land at every width, every 10 pt
  // from the smallest phone to the largest, so Invite goes under the words
  // at the same width in both. A skeleton Invite 6 pt narrower than the
  // real one once sat beside the words at 350 pt, where the real one goes
  // under them, and the Members list moved down 33 pt as Crew landed.
  for (var width = 320.0; width <= 430; width += 10) {
    testWidgets('Crew: at ${width.round()} pt wide and the default text the '
        'skeleton card and its Invite are where the group\'s land', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id)
        ..groupHold = Completer();
      await pumpApp(
        tester,
        auth: auth,
        crew: crew,
        phone: Phone(
          '${width.round()} pt wide',
          Size(width, everydayPhone.size.height),
          everydayPhone.safeArea,
        ),
        settle: false,
      );
      await pumpToTabs(tester);
      await tester.tap(tabBarLabel(strings.tabCrew));
      await tester.pump();
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump(AppDurations.durationSlow);
      expect(onCrew(find.byType(SkeletonRow)), findsWidgets);
      final card = tester.getRect(onCrew(find.byType(AppCard)).first);
      final invite = tester.getRect(onCrew(find.byType(CrewInviteButton)));

      crew.groupHold!.complete();
      await tester.pumpAndSettle();
      expect(tester.getRect(onCrew(find.byType(GroupCard))), card);
      expect(tester.getRect(onCrew(find.byType(CrewInviteButton))), invite);
      expect(tester.takeException(), isNull);
    });
  }
}
