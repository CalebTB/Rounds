// Sprint 1 · Crew and invites: its nine boards, each opened on the same
// fakes its screen tests use, with the boards' sample group, The Usuals.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';

import '../features/crew/crew_test_kit.dart';
import '../features/home/home_support.dart' as home;
import '../features/join/join_or_start_test_world.dart' as join;
import '../features/profile/profile_screen_support.dart';
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_crew_repository.dart';
import 'board_shot.dart';

final _sam = testPeople[0];

/// Sam alone in The Usuals, its owner.
Future<void> _samAlone(WidgetTester tester) async {
  final auth = FakeAuth.signedInAs(_sam);
  final crew = FakeCrewRepository(caller: () => auth.current?.id);
  crew.addGroup(name: 'The Usuals', members: [_sam.id]);
  await pumpApp(tester, auth: auth, crew: crew);
}

/// Home for Sam's group of [members], Sam first.
Future<void> _homeWith(WidgetTester tester, List<TestPerson> members) async {
  final auth = FakeAuth.signedInAs(_sam);
  final world = home.groupOf(auth, members);
  await pumpApp(tester, auth: auth, crew: world.crew);
}

/// Types [text] into [field] on Join or start a group, then puts the
/// keyboard away, so no cursor blinks in the picture.
Future<void> _typed(WidgetTester tester, Finder field, String text) async {
  await join.typeInto(tester, field, text);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

final sprint01Shots = [
  BoardShot(
    board: 'MvpCrew',
    dark: 'DarkCrew',
    open: (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(_sam));
      await openCrew(tester);
    },
  ),
  BoardShot(
    board: 'MvpCrewInvite',
    dark: 'DarkCrewInvite',
    open: (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(_sam));
      await openInvite(tester);
    },
  ),
  BoardShot(
    board: 'MvpCrewSolo',
    dark: 'DarkCrewSolo',
    open: (tester) async {
      await _samAlone(tester);
      await openCrew(tester);
    },
  ),
  BoardShot(board: 'MvpGroup', dark: 'DarkGroup', open: join.openJoin),
  BoardShot(
    board: 'MvpGroupBadCode',
    dark: 'DarkGroupBadCode',
    open: (tester) async {
      await join.openJoin(tester);
      await join.typeInto(tester, join.codeField, '7Q2X');
      await tester.tap(join.mainButton);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'MvpGroupNew',
    dark: 'DarkGroupNew',
    open: (tester) async {
      await join.openJoin(tester);
      await _typed(tester, join.groupNameField, 'The Usuals');
    },
  ),
  BoardShot(
    board: 'MvpHomeNew',
    dark: 'DarkHomeNew',
    open: (tester) => _homeWith(tester, [_sam]),
  ),
  BoardShot(
    board: 'MvpHomeNewJoined',
    dark: 'DarkHomeNewJoined',
    open: (tester) =>
        _homeWith(tester, [_sam, home.jordan, home.alex, home.riley]),
  ),
  BoardShot(board: 'MvpProfile', dark: 'DarkProfile', open: pumpYourProfile),
];
