// Sprint 8 · Crew in full: a new invite link, a member's page with its
// pay links, money, More, Block and blocked, and Group settings for the
// owner (with Remove and Transfer) and for a member (with Leave).
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/member/member_screen.dart';

import '../features/crew/crew_test_kit.dart' show openInvite;
import '../features/member/member_money_kit.dart' show jordanLinks;
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// Goes to [path] in the tabs, and lets it settle.
Future<void> goIn(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(path);
  await tester.pumpAndSettle();
}

/// Taps [finder], once it is scrolled into view, and lets it settle.
Future<void> tapIn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The board world with Jordan's pay links, on [person]'s page.
Future<BoardWorld> _member(
  WidgetTester tester,
  TestPerson person, {
  bool blocked = false,
}) async {
  final world = BoardWorld()..money.putPayLinks(jordan.id, jordanLinks);
  if (blocked) world.blocks.addBlock(sam.id, person.id);
  await world.pump(tester);
  await goIn(tester, AppRoutes.crewMember(person.id));
  return world;
}

/// The member page's More.
Finder get _more => find.descendant(
  of: find.byType(MemberScreen),
  matching: find.byType(AppIconButton),
);

/// Group settings as [me] sees them, Sam the owner.
Future<void> _manage(WidgetTester tester, {TestPerson? me}) async {
  await BoardWorld(me: me).pump(tester);
  await goIn(tester, AppRoutes.crewManage);
}

/// [finder] on Group settings.
Finder _onManage(Finder finder) =>
    find.descendant(of: find.byType(ManageScreen), matching: finder);

/// The button labelled [label] in [name]'s row on Group settings.
Finder _rowButton(String name, String label) => find.descendant(
  of: _onManage(find.widgetWithText(AppListRow, name)),
  matching: find.widgetWithText(AppButton, label),
);

final sprint08CrewShots = [
  BoardShot(
    board: 'MvpCrewInviteNew',
    dark: 'DarkCrewInviteNew',
    open: (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openInvite(tester);
      await tapIn(tester, find.text(strings.inviteNewCode));
    },
  ),
  BoardShot(
    board: 'MvpMember',
    dark: 'DarkMember',
    open: (tester) => _member(tester, jordan),
  ),
  BoardShot(
    board: 'MvpMemberNoPay',
    dark: 'DarkMemberNoPay',
    open: (tester) => _member(tester, riley),
  ),
  BoardShot(
    board: 'MvpMemberMenu',
    dark: 'DarkMemberMenu',
    open: (tester) async {
      await _member(tester, riley);
      await tapIn(tester, _more);
    },
  ),
  BoardShot(
    board: 'MvpMemberBlock',
    dark: 'DarkMemberBlock',
    open: (tester) async {
      await _member(tester, riley);
      await tapIn(tester, _more);
      await tapIn(tester, find.text(strings.memberBlockAction('Riley')));
    },
  ),
  BoardShot(
    board: 'MvpMemberBlocked',
    dark: 'DarkMemberBlocked',
    open: (tester) => _member(tester, riley, blocked: true),
  ),
  BoardShot(board: 'MvpManage', dark: 'DarkManage', open: _manage),
  BoardShot(
    board: 'MvpManagePhoto',
    dark: 'DarkManagePhoto',
    open: (tester) async {
      final world = BoardWorld();
      world.crew.setPhotoElsewhere(world.groupId, '${world.groupId}/p.jpg');
      await world.pump(tester);
      await goIn(tester, AppRoutes.crewManage);
    },
  ),
  BoardShot(
    board: 'MvpManageRemove',
    dark: 'DarkManageRemove',
    open: (tester) async {
      await _manage(tester);
      await tapIn(tester, _rowButton('Jordan', strings.manageRemove).first);
    },
  ),
  BoardShot(
    board: 'MvpManageTransfer',
    dark: 'DarkManageTransfer',
    open: (tester) async {
      await _manage(tester);
      await tapIn(
        tester,
        _onManage(find.widgetWithText(AppListRow, strings.manageTransfer)),
      );
    },
  ),
  BoardShot(
    board: 'MvpManageMember',
    dark: 'DarkManageMember',
    open: (tester) => _manage(tester, me: alex),
  ),
  BoardShot(
    board: 'MvpManageLeave',
    dark: 'DarkManageLeave',
    open: (tester) async {
      await _manage(tester, me: alex);
      await tapIn(tester, _onManage(find.byType(ManageLeaveRow)));
    },
  ),
];
