// The group selector holds on the smallest and the largest phone, at the
// default and the largest text size: the pill, the bar's buttons and every
// line of the open menu can be seen and reached, nothing overflows, and a
// long group name is cut short in the pill rather than push the buttons
// off.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/features/groups/selector/group_selector_row.dart';
import 'package:rounds/features/inbox/bell_button.dart';

import '../../../support/app_harness.dart';
import '../../../support/real_font.dart';
import '../../../support/reachable.dart';
import 'selector_world.dart';

/// A group name as long as the server takes: 40 characters.
const longName = 'The Saturday Morning Pancake Supper Club';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in [1.0, largestTextScale]) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the pill and the bar hold $where', (tester) async {
        final world = SelectorWorld(usualsName: longName);
        await world.pump(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        // The pill is on screen and can be tapped; its name, one line in
        // the bar, is cut short with an ellipsis by design (V2SelectorHome).
        final screen =
            Offset.zero &
            tester.view.physicalSize / tester.view.devicePixelRatio;
        expect(pill, findsOneWidget);
        expect(screen.contains(tester.getTopLeft(pill)), isTrue);
        expect(screen.contains(tester.getBottomRight(pill)), isTrue);
        await expectReachable(
          tester,
          find.byType(BellButton).hitTestable(),
          whole: true,
        );
        await expectReachable(
          tester,
          find.byType(AccountButton).hitTestable(),
          whole: true,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Events, Crew and Money hold the selector over their '
          'titles $where', (tester) async {
        final world = SelectorWorld(usualsName: longName);
        await world.pump(tester, phone: phone, textScale: scale);
        for (final tab in [1, 2, 3]) {
          tester
              .widget<StatefulNavigationShell>(
                find.byType(StatefulNavigationShell),
              )
              .goBranch(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'tab $tab');
          expect(pill, findsOneWidget, reason: 'tab $tab');
          await expectReachable(
            tester,
            find.byType(AccountButton).hitTestable(),
            whole: true,
          );
        }
      });

      testWidgets('the open menu holds $where', (tester) async {
        final world = SelectorWorld(usualsName: longName);
        await world.pump(tester, phone: phone, textScale: scale);
        await openMenu(tester);
        expect(tester.takeException(), isNull);
        for (final name in [longName, 'Climbers', 'Roommates']) {
          await expectReachable(
            tester,
            find.ancestor(
              of: find.text(name),
              matching: find.byType(GroupSelectorRow),
            ),
          );
        }
        await expectReachable(
          tester,
          inMenu(find.text(strings.groupSelectorStartOrJoin)),
          tappable: false,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
