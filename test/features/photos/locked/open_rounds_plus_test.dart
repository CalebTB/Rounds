// Where what leads to Rounds+ goes (`openRoundsPlus`), until `plus-1`
// points it at the Buy screen: the group's Group settings. The crew chat's
// own way in, from over the tabs, is in `crew_chat_limits_together_test`.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/photos/locked/open_rounds_plus.dart';

import '../../../support/router_path.dart';
import '../../event/event_test_kit.dart';

/// Pushes a page inside the Home tab whose one button leads to [groupId]'s
/// Rounds+, and taps it.
Future<void> _follow(
  WidgetTester tester,
  EventWorld world,
  String groupId,
) async {
  await world.pump(tester);
  unawaited(
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: Center(
            child: Consumer(
              builder: (context, ref, _) => GestureDetector(
                onTap: () => openRoundsPlus(context, ref, groupId),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the selected group’s Group settings, in the Crew tab', (
    tester,
  ) async {
    final world = EventWorld(taylor);
    await _follow(tester, world, world.groupId);
    expect(routerPath(tester), AppRoutes.crewManage);
    expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
  });

  testWidgets('another group’s settings over the page, without switching to '
      'it', (tester) async {
    final world = EventWorld(taylor);
    final other = world.crew.addGroup(
      name: 'Book club',
      members: [taylor.id, testPeople[1].id],
    );
    await _follow(tester, world, other);
    expect(
      routerPath(tester),
      AppRoutes.youGroupManageOn(AppRoutes.home, other),
    );
    expect(
      tester.widget<ManageScreen>(find.byType(ManageScreen).last).groupId,
      other,
    );
  });
}
