// A member's profile, its More menu and its Block and Report sheets hold on
// the smallest, an everyday and the largest phone, at the default, twice
// and the largest text: every word readable and none broken, every button
// whole, nothing cut short.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/member/member_blocked_banner.dart';
import 'package:rounds/features/member/member_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_member_actions.dart';
import '../../support/fake_time_zone.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'member_test_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      Future<void> pumpAt(
        WidgetTester tester, {
        FakeBlocksRepository? blocks,
        FakeCrewRepository? crew,
        FakeAuth? auth,
      }) => pumpApp(
        tester,
        auth: auth ?? FakeAuth.signedInAs(alex),
        blocks: blocks,
        crew: crew,
        timeZone: FakeTimeZone.central,
        phone: phone,
        textScale: scale,
      );

      testWidgets('MvpMemberBlocked: nothing is clipped $where', (
        tester,
      ) async {
        final blocks = FakeBlocksRepository()..addBlock(alex.id, sam.id);
        await pumpAt(tester, blocks: blocks);
        // Sam, the owner: the longer of the two group lines.
        await openMember(tester, sam.id);
        expect(tester.takeException(), isNull);

        // Back to Crew: the chevron alone once "Crew" won't fit beside it
        // (TopBar README), as at the largest text on the smallest phone.
        await expectReachable(tester, onMember(find.byType(TopBarBack)));
        await expectReachable(tester, moreButton);
        await expectReachable(tester, onMember(find.text('Sam')));
        await expectReachable(
          tester,
          onMember(find.text('Owner of The Usuals')),
        );
        final banner = onMember(find.byType(MemberBlockedBanner));
        await expectReachable(
          tester,
          find.descendant(of: banner, matching: find.text('You blocked Sam')),
        );
        await expectReachable(
          tester,
          find.descendant(
            of: banner,
            matching: find.text(strings.memberBlockedMessage),
          ),
        );
        await expectReachable(
          tester,
          buttonIn(banner, strings.memberUnblock),
          whole: true,
        );
        await expectReachable(
          tester,
          onMember(find.text(strings.memberBirthdayLabel)),
        );
        await expectReachable(
          tester,
          onMember(find.text('Sunday, Jan 10 · in 43 days')),
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the skeleton holds $where', (tester) async {
        final blocks = FakeBlocksRepository()..hold = Completer<void>();
        await pumpAt(tester, blocks: blocks);
        await openMember(tester, jordan.id, settle: false);
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump();
        expect(onMember(find.byType(MemberSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);

        blocks.hold!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpMemberMenu and MvpMemberBlock: nothing is clipped '
          '$where', (tester) async {
        await pumpAt(tester);
        await openMember(tester, jordan.id);
        await openMenu(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, inSheet('Jordan'), tappable: false);
        await expectReachable(tester, inSheet('Block Jordan'));
        await expectReachable(
          tester,
          inSheet('Hide Jordan’s chat messages from you.'),
        );
        await expectReachable(tester, inSheet('Report Jordan'));
        await expectReachable(
          tester,
          inSheet('Tell the ${AppConfig.appName} team about a problem.'),
        );
        expectNoBrokenWords(tester);

        await tester.ensureVisible(inSheet('Block Jordan'));
        await tester.pumpAndSettle();
        await tester.tap(inSheet('Block Jordan'));
        await tester.pumpAndSettle();
        await expectReachable(tester, inSheet('Block Jordan?'));
        await expectReachable(
          tester,
          inSheet(strings.memberBlockMessage('Jordan', 'The Usuals')),
        );
        await expectReachable(
          tester,
          buttonIn(sheet, 'Block Jordan'),
          whole: true,
        );
        await expectReachable(
          tester,
          buttonIn(sheet, strings.memberCancel),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Report\'s sheet: nothing is clipped $where', (tester) async {
        await pumpAt(tester);
        await openMember(tester, jordan.id);
        await chooseFromMenu(tester, 'Report Jordan');

        await expectReachable(tester, inSheet('Report Jordan?'));
        await expectReachable(
          tester,
          inSheet(strings.memberReportMessage(AppConfig.appName, 'Jordan')),
        );
        await expectReachable(
          tester,
          buttonIn(sheet, 'Report Jordan'),
          whole: true,
        );
        await expectReachable(
          tester,
          buttonIn(sheet, strings.memberCancel),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      FakeCrewRepository crewFor(FakeAuth auth) =>
          FakeCrewRepository.allInOneGroup(
            caller: () => auth.current?.id,
            clock: FakeClock(testToday),
          );

      testWidgets('someone gone: nothing is clipped $where', (tester) async {
        final auth = FakeAuth.signedInAs(alex);
        final crew = crewFor(auth);
        crew.removeElsewhere(crew.groupOf(alex.id)!, jordan.id);
        await pumpAt(tester, auth: auth, crew: crew);
        await openMember(tester, jordan.id);

        await expectReachable(
          tester,
          onMember(find.text(strings.memberGoneTitle)),
        );
        await expectReachable(
          tester,
          onMember(find.text(strings.memberGoneMessage)),
        );
        expectNoBrokenWords(
          tester,
          // EmptyState draws its `title-2` heading as plain text, and
          // "anymore" at the largest text is wider than all the room it
          // gives on the smallest phone. It should shrink to fit, as
          // `WidestWordFits` does elsewhere: a change to the shared
          // EmptyState, asked for in Sprint 8's hand-off. Once it shrinks,
          // this goes stale and fails, and comes out.
          widerThanBox: {
            if (phone == smallestPhone && scale == largestTextScale)
              strings.memberGoneTitle,
          },
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('a load that failed: nothing is clipped $where', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(alex);
        final crew = crewFor(auth)
          ..groupError = const CrewFailure(CrewProblem.unreachable);
        await pumpAt(tester, auth: auth, crew: crew);
        await openMember(tester, jordan.id);

        await expectReachable(
          tester,
          onMember(find.text(strings.memberLoadFailedTitle)),
        );
        await expectReachable(
          tester,
          onMember(find.text(strings.memberLoadFailedMessage)),
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
