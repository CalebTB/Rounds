// The Crew tab, with its birthdays (Sprint 8), and Invite to group, with
// Make a new code and its sheet, hold on the smallest, an everyday and
// the largest phone, at the default and the largest text: every word
// readable and none broken, every button whole, nothing cut short.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_birthday_card.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/invite_new_code_button.dart';
import 'package:rounds/features/crew/invite_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'crew_test_kit.dart';
import '../../support/selector_reachable.dart';

Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

void main() {
  setUpAll(loadRoboto);
  final sam = testPeople[0];
  final jordan = testPeople[1];

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpCrew: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(jordan),
          phone: phone,
          textScale: scale,
        );
        await openCrew(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, topBarText(strings.tabCrew));
        await expectReachable(
          tester,
          onCrew(find.byType(AccountButton)),
          tappable: false,
        );
        await expectReachable(
          tester,
          onCrew(textOutsideSelector('The Usuals')),
        );
        await expectReachable(
          tester,
          onCrew(find.text(strings.crewMemberCount(7))),
        );
        await expectReachable(tester, button(strings.crewInvite), whole: true);
        await expectReachable(
          tester,
          onCrew(find.byType(AppIconButton)),
          whole: true,
        );
        await expectReachable(
          tester,
          onCrew(find.text(strings.birthdaysHeading)),
        );
        for (final card in onCrew(
          find.byType(CrewBirthdayCard),
        ).evaluate().toList()) {
          await expectReachable(
            tester,
            find.byElementPredicate((e) => e == card),
            whole: true,
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onCrew(find.text(strings.crewMembersHeading)),
        );
        for (final person in testPeople) {
          final title = person == jordan ? strings.crewYou : person.firstName;
          await expectReachable(
            tester,
            rowFor(title),
            whole: true,
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onCrew(find.widgetWithText(AppChip, strings.crewOwner)),
          tappable: false,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpCrewSolo: nothing is clipped $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final crew = FakeCrewRepository(caller: () => auth.current?.id)
          ..addGroup(name: 'The Usuals', members: [sam.id]);
        await pumpApp(
          tester,
          auth: auth,
          crew: crew,
          phone: phone,
          textScale: scale,
        );
        await openCrew(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          onCrew(find.text(strings.crewMemberCount(1))),
        );
        await expectReachable(
          tester,
          rowFor(strings.crewYou),
          whole: true,
          tappable: false,
        );
        await expectReachable(tester, onCrew(find.text(strings.crewSoloTitle)));
        await expectReachable(
          tester,
          onCrew(find.text(strings.crewSoloMessage)),
        );
        await expectReachable(
          tester,
          button(strings.crewSoloAction),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Crew couldn\'t load: nothing is clipped $where', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(sam);
        final crew = FakeCrewRepository.allInOneGroup(
          caller: () => auth.current?.id,
        )..groupError = Exception('offline');
        await pumpApp(
          tester,
          auth: auth,
          crew: crew,
          phone: phone,
          textScale: scale,
        );
        await openCrew(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          onCrew(find.text(strings.crewLoadFailedTitle)),
        );
        await expectReachable(
          tester,
          onCrew(find.text(strings.crewLoadFailedMessage)),
        );
        await expectReachable(
          tester,
          button(strings.errorStateTryAgain),
          whole: true,
        );
        expectNoBrokenWords(tester);
      });

      testWidgets('Crew loading: the skeleton fits $where', (tester) async {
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
        // Past the quiet start, once the skeleton has faded in.
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump(AppDurations.durationSlow);
        expect(tester.takeException(), isNull);
        expect(onCrew(find.byType(SkeletonRow)), findsWidgets);
        expectNoBrokenWords(tester);

        crew.groupHold!.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('MvpCrewInvite: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(sam),
          phone: phone,
          textScale: scale,
        );
        await openInvite(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, topBarText(strings.tabCrew));
        await expectReachable(tester, onInvite(find.text(strings.inviteTitle)));
        await expectReachable(
          tester,
          onInvite(find.text(strings.inviteNote('The Usuals'))),
        );
        await expectReachable(
          tester,
          onInvite(find.text(strings.inviteCodeLabel)),
        );
        await expectReachable(tester, onInvite(find.text('K7Q2XM')));
        final code = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: onInvite(find.text('K7Q2XM')),
            matching: find.byType(RichText),
          ),
        );
        double lineOf(int offset) =>
            code.getOffsetForCaret(TextPosition(offset: offset), Rect.zero).dy;
        expect(lineOf(5), lineOf(0), reason: 'the code never breaks');
        for (final copy in [0, 1]) {
          await expectReachable(
            tester,
            onInvite(find.byType(CopyButton)).at(copy),
            whole: true,
          );
        }
        await expectReachable(
          tester,
          onInvite(find.text(strings.crewInviteLinkLabel)),
        );
        await expectReachable(
          tester,
          onInvite(find.text('…/join/K7Q2XM')),
          whole: true,
        );
        await expectReachable(
          tester,
          onInvite(find.byType(QrImageView)),
          whole: true,
        );
        await expectReachable(
          tester,
          onInvite(find.text(strings.crewInviteLinkQrHint)),
        );
        await expectReachable(
          tester,
          button(strings.crewInviteLinkTextIt, on: InviteScreen),
          whole: true,
        );
        await expectReachable(
          tester,
          button(strings.inviteShare, on: InviteScreen),
          whole: true,
        );
        await expectReachable(
          tester,
          onInvite(find.text('Works until Sat, Dec 5.')),
        );
        await expectReachable(
          tester,
          onInvite(find.byType(InviteNewCodeButton)),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Make a new link? (MvpCrewInviteNew): nothing is clipped '
          '$where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(sam),
          phone: phone,
          textScale: scale,
        );
        await openInvite(tester);
        await tester.ensureVisible(onInvite(find.byType(InviteNewCodeButton)));
        await tester.pumpAndSettle();
        await tester.tap(onInvite(find.byType(InviteNewCodeButton)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await expectReachable(tester, find.text(strings.inviteNewCodeTitle));
        await expectReachable(tester, find.text(strings.inviteNewCodeMessage));
        await expectReachable(
          tester,
          find.widgetWithText(AppButton, strings.inviteNewCodeConfirm).first,
          whole: true,
        );
        await expectReachable(
          tester,
          find.widgetWithText(AppButton, strings.inviteNewCodeCancel).first,
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Invite couldn\'t load: nothing is clipped $where', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(sam);
        final crew = FakeCrewRepository.allInOneGroup(
          caller: () => auth.current?.id,
        )..inviteFailure = const CrewFailure(CrewProblem.unreachable);
        await pumpApp(
          tester,
          auth: auth,
          crew: crew,
          phone: phone,
          textScale: scale,
        );
        await openInvite(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(
          tester,
          onInvite(find.text(strings.inviteLoadFailedTitle)),
        );
        await expectReachable(
          tester,
          onInvite(find.text(strings.inviteLoadFailedMessage)),
        );
        await expectReachable(
          tester,
          button(strings.errorStateTryAgain, on: InviteScreen),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the coral Invite is drawn button-sm tall, as Copy is, with a '
      'tap-min target', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
    await openCrew(tester);

    final invite = button(strings.crewInvite);
    final pill = find
        .descendant(of: invite, matching: find.byType(DecoratedBox))
        .first;
    // MvpCrew: `min-height: var(--button-sm); padding: 0 var(--space-4)`.
    expect(tester.getSize(pill).height, AppSizes.buttonSm);
    expect(
      tester.getSize(invite).height,
      greaterThanOrEqualTo(AppSizes.tapMin),
    );
    expect(tester.getSize(invite).width, greaterThanOrEqualTo(AppSizes.tapMin));
    expectNoBrokenWords(tester);
  });

  // A tablet, wider than content-max plus the margins.
  const tablet = Phone(
    'tablet 820x1180',
    Size(820, 1180),
    FakeViewPadding(top: 24, bottom: 20),
  );

  testWidgets('on a wide screen Crew\'s column stops at content-max, with the '
      'margins outside it, as Home\'s and the error state\'s do', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(jordan), phone: tablet);
    await openCrew(tester);

    final card = tester.getRect(onCrew(find.byType(GroupCard)));
    expect(card.width, AppSizes.contentMax);
    expect(card.center.dx, tablet.size.width / 2);
    expect(
      tester.getRect(onCrew(find.byType(AppListGroup))).width,
      AppSizes.contentMax,
    );

    expectNoBrokenWords(tester);

    await openInvite(tester);
    expect(
      tester.getRect(onInvite(find.byType(AppListGroup))).width,
      AppSizes.contentMax,
    );
    expectNoBrokenWords(tester);
  });
}
