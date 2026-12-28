// Where what leads to Rounds+ goes (`openRoundsPlus`): the group's Buy
// screen, over the page it was opened from. The crew chat's own way in,
// from over the tabs, is in `crew_chat_limits_together_test`.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/photos/locked/open_rounds_plus.dart';
import 'package:rounds/features/plus/buy/buy_header.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';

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
            child: Builder(
              builder: (context) => GestureDetector(
                onTap: () => openRoundsPlus(context, groupId),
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
  for (final another in [false, true]) {
    testWidgets('${another ? 'another' : 'the selected'} group’s Buy screen, '
        'and closing it comes back to the page', (tester) async {
      final world = EventWorld(taylor);
      final groupId = another
          ? world.crew.addGroup(
              name: 'Book club',
              members: [taylor.id, testPeople[1].id],
            )
          : world.groupId;
      await _follow(tester, world, groupId);
      expect(tester.widget<BuyScreen>(find.byType(BuyScreen)).groupId, groupId);

      await tester.tap(find.byType(BuyClose));
      await tester.pumpAndSettle();
      expect(find.byType(BuyScreen), findsNothing);
      expect(find.text('go').hitTestable(), findsOneWidget);
      expect(routerPath(tester), AppRoutes.home);
    });
  }
}
