// While Crew and Invite to group load, their skeletons are the shape of
// what lands, so nothing on screen moves when it does (Loading README,
// Skeleton: "Match the real layout's row height so nothing jumps when
// content lands"). Measured on the real font, at the default and a large
// text size.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_layout.dart';
import 'package:rounds/features/crew/invite_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/real_font.dart';
import 'crew_test_kit.dart';

Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

void main() {
  setUpAll(loadRoboto);
  final sam = testPeople[0];
  const phones = [smallestPhone, everydayPhone, largestPhone];

  for (final phone in phones) {
    for (final scale in [1.0, 2.0]) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Invite: the Code row is as tall while the code loads as '
          'once it lands, so Share never moves, $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final crew = HeldCrew.usuals(caller: () => auth.current?.id);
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
        expect(onInvite(find.byType(SkeletonText)), findsOneWidget);
        final row = tester.getRect(onInvite(find.byType(AppListGroup)));
        final share = tester.getRect(
          button(strings.inviteShare, on: InviteScreen),
        );

        crew.inviteHold!.complete();
        await tester.pumpAndSettle();
        expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
        expect(tester.getRect(onInvite(find.byType(AppListGroup))), row);
        expect(
          tester.getRect(button(strings.inviteShare, on: InviteScreen)),
          share,
        );
        expect(tester.takeException(), isNull);
      });

      // The skeleton can't know the group's name. Its words are held as wide
      // as "Just you so far", about as wide as "The Usuals", so the card
      // wraps where the real one does. On the smallest phone at 2x text the
      // name itself takes two lines, which no skeleton can know before the
      // name arrives: that case is left out here.
      final nameFitsOneLine = !(phone == smallestPhone && scale == 2.0);

      testWidgets(
        'Crew: the skeleton card, heading and rows are where the '
        'group lands, $where',
        skip: !nameFitsOneLine,
        (tester) async {
          final auth = FakeAuth.signedInAs(sam);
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
          final card = tester.getRect(onCrew(find.byType(AppCard)));
          final heading = tester.getRect(
            onCrew(find.byType(CrewSectionHeading)),
          );
          final firstRow = tester.getRect(
            onCrew(find.byType(SkeletonRow)).first,
          );

          crew.groupHold!.complete();
          await tester.pumpAndSettle();
          expect(tester.getRect(onCrew(find.byType(GroupCard))), card);
          expect(
            tester.getRect(onCrew(find.byType(CrewSectionHeading))),
            heading,
          );
          expect(
            tester.getRect(onCrew(find.byType(AppListRow)).first),
            firstRow,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
