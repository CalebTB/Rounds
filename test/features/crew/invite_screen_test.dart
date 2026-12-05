// Invite to group (MvpCrewInvite, decisions 1 to 3): the code with Copy,
// Share through the share interface with the approved message, the real end
// date, and the code asked for fresh each time the screen opens. The QR,
// the Link row and Text it (Sprint 13) are in invite_link_test.dart.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/invite_code_row.dart';
import 'package:rounds/features/crew/invite_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_share_sheet.dart';
import '../../support/fake_time_zone.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];

/// [finder] on Invite to group only.
Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

Finder shareButton() => button(strings.inviteShare, on: InviteScreen);

/// The Code row's Copy, not the Link row's.
Finder codeCopy() => find.descendant(
  of: find.byType(InviteCodeRow),
  matching: find.byType(CopyButton),
);

void main() {
  group('MvpCrewInvite', () {
    testWidgets('"Invite friends", the line naming the group, the Code row '
        'with Copy, Share, and the day it stops working', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openInvite(tester);

      expect(onInvite(find.text(strings.inviteTitle)), findsOneWidget);
      expect(
        onInvite(
          find.text(
            'Anyone with the QR, the code or the link joins The Usuals.',
          ),
        ),
        findsOneWidget,
      );
      expect(onInvite(find.text(strings.inviteCodeLabel)), findsOneWidget);
      // The fake's first fresh code, six characters (decision 4).
      expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
      expect(onInvite(codeCopy()), findsOneWidget);
      final share = tester.widget<AppButton>(shareButton());
      // In `fill` beside the plum Text it, from Sprint 13.
      expect(share.tone, AppButtonTone.secondary);
      expect(share.size, AppButtonSize.large);
      expect(share.icon, AppIcons.share);
      // Seven days from Sat, Nov 28, in the phone's language (decision 3).
      expect(onInvite(find.text('Works until Sat, Dec 5.')), findsOneWidget);
    });

    testWidgets('one group of two rows, Code and Link, each with Copy; two '
        'buttons, Text it and Share', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openInvite(tester);

      // Make a new link is a quiet link (invite_new_code_test.dart).
      expect(onInvite(find.byType(AppListGroup)), findsOneWidget);
      expect(onInvite(find.byType(CopyButton)), findsNWidgets(2));
      expect(onInvite(find.byType(AppButton)), findsNWidgets(2));
    });

    testWidgets('Text it and Share sit side by side, half the width each', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openInvite(tester);

      final text = tester.getRect(
        button(strings.crewInviteLinkTextIt, on: InviteScreen),
      );
      final share = tester.getRect(shareButton());
      final row = tester.getRect(onInvite(find.byType(AppListGroup)));
      expect(text.left, row.left);
      expect(share.right, row.right);
      expect(share.left - text.right, AppSpacing.space2);
      expect(text.width, share.width);
      expect(text.top, share.top);
      expect(text.height, share.height);
      expect(share.height, greaterThanOrEqualTo(AppSizes.buttonLg));
    });

    testWidgets('back reads Crew and returns there, the tab bar kept', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openCrew(tester);
      await tester.tap(button(strings.crewInvite));
      await tester.pumpAndSettle();
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);

      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(find.byType(InviteScreen), findsNothing);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });
  });

  group('Copy and Share', () {
    testWidgets('Copy puts the code on the clipboard and says Copied', (
      tester,
    ) async {
      final clipboard = PhoneClipboard(tester);
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openInvite(tester);

      await tester.tap(codeCopy());
      await tester.pump();
      expect(clipboard.copied, ['K7Q2XM']);
      await tester.pump(AppDurations.durationFast);
      expect(
        onInvite(find.text(strings.copyButtonCopied)).hitTestable(),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('Share opens the share sheet with the approved message, the '
        'code in it', (tester) async {
      final share = FakeShareSheet();
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam), share: share);
      await openInvite(tester);

      await tester.tap(shareButton());
      await tester.pumpAndSettle();
      expect(share.shared, [
        'Join The Usuals on ${AppConfig.appName}: '
            '${InviteLinks.build('K7Q2XM')} or type the code K7Q2XM.',
      ]);
      expect(share.origins.single, tester.getRect(shareButton()));
    });

    testWidgets('when the share sheet won\'t open, a toast says so and its '
        'Retry opens it again', (tester) async {
      final share = FakeShareSheet()..error = Exception('no sheet');
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam), share: share);
      await openInvite(tester);

      await tester.tap(shareButton());
      await tester.pumpAndSettle();
      expect(
        find.text(strings.inviteShareFailed).hitTestable(),
        findsOneWidget,
      );

      share.error = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(share.shared, hasLength(2));
      expect(share.shared.last, contains('K7Q2XM'));
    });
  });

  group('a fresh code each time', () {
    testWidgets('the code is asked for each time the screen opens, and one '
        'that ran out is replaced', (tester) async {
      final clock = FakeClock(testToday);
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam), clock: clock);
      await openCrew(tester);
      await tester.tap(button(strings.crewInvite));
      await tester.pumpAndSettle();
      expect(onInvite(find.text('K7Q2XM')), findsOneWidget);

      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      clock.current = testToday.add(const Duration(days: 8));
      await tester.tap(button(strings.crewInvite));
      await tester.pumpAndSettle();
      expect(onInvite(find.text('K7Q2XM')), findsNothing);
      expect(onInvite(find.text('P3R8TN')), findsOneWidget);
      expect(onInvite(find.text('Works until Sun, Dec 13.')), findsOneWidget);
    });

    testWidgets('a code still good is the same one when it opens again', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      );
      await pumpApp(tester, auth: auth, crew: crew);
      await openCrew(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(button(strings.crewInvite));
        await tester.pumpAndSettle();
        expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
        await tester.tap(topBarText(strings.tabCrew));
        await tester.pumpAndSettle();
      }
      expect(crew.invitesAsked, hasLength(2));
    });
  });

  group('loading', () {
    testWidgets('while the code comes, the Code row shows a skeleton after '
        'the quiet wait, and Share waits', (tester) async {
      final semantics = tester.ensureSemantics();
      final clipboard = PhoneClipboard(tester);
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id);
      await pumpApp(tester, auth: auth, crew: crew);
      crew.inviteHold = Completer();
      await openInvite(tester, settle: false);
      await tester.pump();

      // The code's line and the link's.
      final skeleton = onInvite(find.byType(SkeletonText));
      expect(skeleton, findsNWidgets(2));
      expect(shown(tester, skeleton.first), isFalse, reason: 'quiet at first');
      expect(onInvite(find.text(strings.inviteCodeLabel)), findsOneWidget);
      expect(tester.widget<AppButton>(shareButton()).onPressed, isNull);

      await tester.pump(LoadingTiming.quietFor);
      expect(shown(tester, skeleton.first), isTrue);

      // Copy waits for the code. Its place is held at its size, so nothing
      // moves when the code lands, but nothing there shows, is read out or
      // answers a tap.
      final copy = codeCopy();
      expect(shown(tester, copy), isFalse);
      expect(copy.hitTestable(), findsNothing);
      expect(find.bySemanticsLabel(strings.inviteCopyCodeLabel), findsNothing);
      expect(find.bySemanticsLabel(strings.copyButtonCopy), findsNothing);
      await tester.tapAt(tester.getCenter(copy));
      await tester.pump();
      expect(clipboard.copied, isEmpty);
      semantics.dispose();

      crew.inviteHold!.complete();
      await tester.pumpAndSettle();
      expect(skeleton, findsNothing);
      expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
      expect(tester.widget<AppButton>(shareButton()).onPressed, isNotNull);
      expect(onInvite(find.text('Works until Sat, Dec 5.')), findsOneWidget);
    });

    testWidgets('a code that takes more than 10 seconds gives way to Try '
        'again', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = HeldCrew.usuals(caller: () => auth.current?.id);
      await pumpApp(tester, auth: auth, crew: crew);
      crew.inviteHold = Completer();
      await openInvite(tester, settle: false);
      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pump(AppDurations.durationFast);
      expect(
        onInvite(find.text(strings.inviteLoadFailedTitle)).hitTestable(),
        findsOneWidget,
      );

      crew.inviteHold!.complete();
      await tester.tap(button(strings.errorStateTryAgain, on: InviteScreen));
      await tester.pumpAndSettle();
      expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
    });
  });

  group('the end date', () {
    // 03:00 UTC on Sun, Dec 6: still Sat, Dec 5 six hours behind UTC, and
    // already Sun, Dec 6 twelve hours ahead (decision 3). The phone's zone
    // comes through the zone interface; the system zone's own sums are
    // proved in test/core/clock/system_time_zone_test.dart.
    final ends = DateTime.utc(2026, 12, 6, 3);
    for (final (name, zone, day) in [
      ('CST6', const FakeTimeZone(Duration(hours: -6)), 'Sat, Dec 5'),
      ('NZST-12', const FakeTimeZone(Duration(hours: 12)), 'Sun, Dec 6'),
    ]) {
      testWidgets('the phone\'s own time zone picks the day: $day in $name', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(sam);
        final crew = FakeCrewRepository(caller: () => auth.current?.id);
        final groupId = crew.addGroup(
          name: 'The Usuals',
          members: [for (final person in testPeople) person.id],
        );
        crew.addInvite(groupId, 'K7Q2XM', expiresAt: ends);
        await pumpApp(tester, auth: auth, crew: crew, timeZone: zone);
        await openInvite(tester);

        expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
        expect(onInvite(find.text('Works until $day.')), findsOneWidget);
      });
    }
  });

  group('couldn\'t load', () {
    testWidgets('a failed code shows the error state, and Try again gets one', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      );
      await pumpApp(tester, auth: auth, crew: crew);
      crew.inviteFailure = const CrewFailure(CrewProblem.unreachable);
      await openInvite(tester);

      final error = onInvite(find.byType(ErrorState));
      expect(error, findsOneWidget);
      expect(
        onInvite(find.text(strings.inviteLoadFailedTitle)),
        findsOneWidget,
      );
      expect(
        onInvite(find.text(strings.inviteLoadFailedMessage)),
        findsOneWidget,
      );
      expect(onInvite(find.byType(CopyButton)), findsNothing);

      crew.inviteFailure = null;
      await tester.tap(button(strings.errorStateTryAgain, on: InviteScreen));
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
    });
  });
}
