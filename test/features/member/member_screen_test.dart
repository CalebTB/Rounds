// A member's profile (MvpMember, MvpMemberMenu): their avatar, name and
// part in the group, and their next birthday with its weekday and
// countdown, never a year or an age; for someone else, the pay links and
// "Between you two" (Sprint 10; in full in member_money_test.dart). More
// shows for others only. Its first load,
// a load that fails, someone who has left, back to Crew and pull to
// refresh.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/member/blocks_repository.dart';
import 'package:rounds/features/member/member_birthday_card.dart';
import 'package:rounds/features/member/member_header.dart';
import 'package:rounds/features/member/member_screen.dart';
import 'package:rounds/features/member/member_skeleton.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_member_actions.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_time_zone.dart';
import '../crew/crew_test_kit.dart' show openCrew;
import 'member_test_kit.dart';

/// The app on [auth]'s phone, in Central, on the tests' day. [before]
/// changes the crew before the app first reads it: Home and Crew keep the
/// group they read, as the profile then does.
Future<FakeCrewRepository> pumpAs(
  WidgetTester tester, {
  required FakeAuth auth,
  FakeBlocksRepository? blocks,
  FakeProfileRepository? profiles,
  FakeClock? clock,
  void Function(FakeCrewRepository crew)? before,
}) async {
  final now = clock ?? FakeClock(testToday);
  final crew = FakeCrewRepository.allInOneGroup(
    caller: () => auth.current?.id,
    profiles: profiles,
    clock: now,
  );
  before?.call(crew);
  await pumpApp(
    tester,
    auth: auth,
    crew: crew,
    blocks: blocks,
    profiles: profiles,
    clock: now,
    timeZone: FakeTimeZone.central,
  );
  return crew;
}

void main() {
  group('MvpMember', () {
    testWidgets('a member: their initial, "Jordan", "In The Usuals", and '
        'the Birthday card with "Thursday, Feb 11 · in 75 days"', (
      tester,
    ) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);

      final avatar = tester.widget<AppAvatar>(onMember(find.byType(AppAvatar)));
      expect(avatar.name, 'Jordan');
      expect(avatar.size, AvatarSize.lg);
      // Jordan's own colour, the same in every group.
      expect(avatar.color, AvatarColor.forPerson(jordan.id));
      expect(onMember(find.text('Jordan')), findsOneWidget);
      expect(onMember(find.text('In The Usuals')), findsOneWidget);
      expect(onMember(find.text(strings.memberBirthdayLabel)), findsOneWidget);
      expect(
        onMember(find.text('Thursday, Feb 11 · in 75 days')),
        findsOneWidget,
      );
      final tile = tester.widget<DateTile>(onMember(find.byType(DateTile)));
      expect((tile.day.month, tile.day.day), (2, 11));
      expect(tile.state, DateTileState.answered);
      expect(onMember(find.byType(AppCard)), findsOneWidget);
    });

    testWidgets('the owner reads "Owner of The Usuals", in their own colour', (
      tester,
    ) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, sam.id);

      expect(onMember(find.text('Owner of The Usuals')), findsOneWidget);
      expect(
        onMember(find.text('Sunday, Jan 10 · in 43 days')),
        findsOneWidget,
      );
      final avatar = tester.widget<AppAvatar>(onMember(find.byType(AppAvatar)));
      expect(avatar.color, AvatarColor.forPerson(sam.id));
    });

    testWidgets('a birthday today reads "today", and tomorrow "tomorrow"', (
      tester,
    ) async {
      // Noon in Central on Jordan's birthday.
      final clock = FakeClock(DateTime.utc(2027, 2, 11, 18));
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex), clock: clock);
      await openMember(tester, jordan.id);
      expect(onMember(find.text('Thursday, Feb 11 · today')), findsOneWidget);

      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      clock.current = DateTime.utc(2027, 2, 10, 18);
      await openMember(tester, jordan.id);
      expect(
        onMember(find.text('Thursday, Feb 11 · tomorrow')),
        findsOneWidget,
      );
    });

    testWidgets('no birth year or age shows, even for someone who saved one', (
      tester,
    ) async {
      final profiles = FakeProfileRepository.everyone();
      await profiles.saveProfile(
        jordan.id,
        ProfileDraft(
          firstName: 'Jordan',
          birthMonth: 2,
          birthDay: 11,
          birthYear: 1994,
        ),
      );
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex), profiles: profiles);
      await openMember(tester, jordan.id);

      expect(onMember(find.text('Jordan')), findsOneWidget);
      expect(onMember(find.textContaining('1994')), findsNothing);
      // No year at all: not the birth year, nor the next birthday's.
      expect(onMember(find.textContaining(RegExp(r'\d{4}'))), findsNothing);
      expect(
        onMember(find.textContaining(RegExp('age|old|turn'))),
        findsNothing,
      );
    });

    testWidgets('someone else\'s profile has "Pay Jordan" and "Between you '
        'two" under the birthday (Sprint 10)', (tester) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);

      // With no costs and no pay links: MvpMemberNoPay's two lines.
      expect(onMember(find.text('PAY JORDAN')), findsOneWidget);
      expect(onMember(find.text(strings.settleNoPayLinks)), findsOneWidget);
      expect(onMember(find.text('BETWEEN YOU TWO')), findsOneWidget);
      expect(
        onMember(find.text(strings.memberMoneySquareTitle)),
        findsOneWidget,
      );
      expect(onMember(find.byType(AppCard)), findsOneWidget);
      expect(
        tester.getRect(onMember(find.text('PAY JORDAN'))).top,
        greaterThan(
          tester.getRect(onMember(find.byType(MemberBirthdayCard))).bottom,
        ),
      );
    });

    testWidgets('More is in the top bar for someone else, labelled for them', (
      tester,
    ) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);

      final more = tester.widget<AppIconButton>(moreButton);
      expect(more.icon, AppIcons.more);
      expect(more.semanticLabel, strings.memberMoreLabel('Jordan'));
    });

    testWidgets('your own profile, as a link can open it, has no More', (
      tester,
    ) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, alex.id);

      expect(onMember(find.text('Alex')), findsOneWidget);
      expect(onMember(find.text('In The Usuals')), findsOneWidget);
      expect(
        onMember(find.text('Friday, Mar 12 · in 104 days')),
        findsOneWidget,
      );
      expect(moreButton, findsNothing);
      // Nobody pays themselves: no pay links, no balance.
      expect(onMember(find.textContaining('PAY')), findsNothing);
      expect(onMember(find.text('BETWEEN YOU TWO')), findsNothing);
    });

    testWidgets('the owner\'s own profile has no More either', (tester) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(sam));
      await openMember(tester, sam.id);

      expect(onMember(find.text('Owner of The Usuals')), findsOneWidget);
      expect(moreButton, findsNothing);
    });

    testWidgets('back reads Crew and returns there, the tab bar kept', (
      tester,
    ) async {
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openCrew(tester);
      await openMember(tester, jordan.id);
      expect(find.byType(MemberScreen), findsOneWidget);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);

      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      expect(find.byType(MemberScreen), findsNothing);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });
  });

  group('loading and failing', () {
    testWidgets('the first load shows the skeleton after the quiet start, '
        'then the profile', (tester) async {
      final blocks = FakeBlocksRepository()..hold = Completer<void>();
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id, settle: false);
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump();

      expect(onMember(find.byType(MemberSkeleton)), findsOneWidget);
      expect(onMember(find.byType(MemberHeader)), findsNothing);
      expect(moreButton, findsNothing);

      blocks.hold!.complete();
      await tester.pumpAndSettle();
      expect(onMember(find.byType(MemberSkeleton)), findsNothing);
      expect(onMember(find.byType(MemberHeader)), findsOneWidget);
      expect(onMember(find.byType(MemberBirthdayCard)), findsOneWidget);
      expect(moreButton, findsOneWidget);
    });

    testWidgets('a group that can\'t be read shows the error state, and Try '
        'again loads it', (tester) async {
      final crew = await pumpAs(
        tester,
        auth: FakeAuth.signedInAs(alex),
        before: (crew) =>
            crew.groupError = const CrewFailure(CrewProblem.unreachable),
      );
      await openMember(tester, jordan.id);

      expect(
        onMember(find.text(strings.memberLoadFailedTitle)),
        findsOneWidget,
      );
      expect(
        onMember(find.text(strings.memberLoadFailedMessage)),
        findsOneWidget,
      );
      expect(moreButton, findsNothing);

      crew.groupError = null;
      await tester.tap(
        buttonIn(onMember(find.byType(ErrorState)), strings.errorStateTryAgain),
      );
      await tester.pumpAndSettle();
      expect(onMember(find.text('Jordan')), findsOneWidget);
      expect(moreButton, findsOneWidget);
    });

    testWidgets('a block that can\'t be read shows the error state too, and '
        'Try again reads it', (tester) async {
      final blocks = FakeBlocksRepository()
        ..readFailure = const MemberActionFailure();
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);

      expect(
        onMember(find.text(strings.memberLoadFailedTitle)),
        findsOneWidget,
      );

      blocks
        ..readFailure = null
        ..addBlock(alex.id, jordan.id);
      await tester.tap(
        buttonIn(onMember(find.byType(ErrorState)), strings.errorStateTryAgain),
      );
      await tester.pumpAndSettle();
      expect(
        onMember(find.text(strings.memberBlockedTitle('Jordan'))),
        findsOneWidget,
      );
    });

    testWidgets('a load that never answers gives up after 10 seconds', (
      tester,
    ) async {
      final blocks = FakeBlocksRepository()..hold = Completer<void>();
      await pumpAs(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id, settle: false);
      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pump();

      expect(
        onMember(find.text(strings.memberLoadFailedTitle)),
        findsOneWidget,
      );
      blocks.hold!.complete();
      await tester.pumpAndSettle();
      expect(onMember(find.text('Jordan')), findsOneWidget);
    });
  });

  group('someone no longer in the group', () {
    testWidgets('a link to someone removed says so, with no More', (
      tester,
    ) async {
      await pumpAs(
        tester,
        auth: FakeAuth.signedInAs(alex),
        before: (crew) =>
            crew.removeElsewhere(crew.groupOf(alex.id)!, jordan.id),
      );
      await openMember(tester, jordan.id);

      expect(onMember(find.text(strings.memberGoneTitle)), findsOneWidget);
      expect(onMember(find.text(strings.memberGoneMessage)), findsOneWidget);
      expect(onMember(find.text('Jordan')), findsNothing);
      expect(moreButton, findsNothing);
      expect(onMember(find.byType(EmptyState)), findsOneWidget);
    });

    testWidgets('someone who leaves while their profile shows: a pull down '
        'says they have gone', (tester) async {
      final crew = await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);
      expect(onMember(find.text('Jordan')), findsOneWidget);

      crew.removeElsewhere(crew.groupOf(alex.id)!, jordan.id);
      await tester.fling(
        onMember(find.byType(ListView)),
        const Offset(0, 500),
        1000,
      );
      await tester.pumpAndSettle();

      expect(onMember(find.text(strings.memberGoneTitle)), findsOneWidget);
      expect(moreButton, findsNothing);
    });
  });

  testWidgets('a pull down reads the group again: a new owner shows', (
    tester,
  ) async {
    final crew = await pumpAs(tester, auth: FakeAuth.signedInAs(alex));
    await openMember(tester, jordan.id);
    expect(onMember(find.text('In The Usuals')), findsOneWidget);

    crew.transferElsewhere(crew.groupOf(alex.id)!, jordan.id);
    await tester.fling(
      onMember(find.byType(ListView)),
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();
    expect(onMember(find.text('Owner of The Usuals')), findsOneWidget);
  });
}
