import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show Row;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/tab_scroll.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/new_event_button.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';

void main() {
  testWidgets('Home carries its large title under the top bar', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));

    expect(
      find.descendant(
        of: find.byType(AppLargeTitle),
        matching: find.text(strings.tabHome),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping the current tab takes its list back to the top', (
    tester,
  ) async {
    // Small phone, large text, so Home's content is taller than the screen.
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(testPeople.first),
      phone: smallestPhone,
      textScale: 3,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    final scroll = container.read(tabScrollProvider(AppRoutes.home));
    expect(scroll.position.maxScrollExtent, greaterThan(0));

    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();

    expect(scroll.offset, 0);
  });

  testWidgets('a sheet puts space-4 between its grabber and its header', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));
    // New event's sheet (Sprint 5): the top bar avatar opens Your profile
    // now, not a sheet (Sprint 11).
    await tester.tap(
      find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(NewEventButton),
      ),
    );
    await tester.pumpAndSettle();

    final sheet = find.byType(AppSheetPanel);
    final grabber = find.descendant(
      of: sheet,
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_Grabber',
      ),
    );
    final close = find.descendant(
      of: sheet,
      matching: find.byType(AppIconButton),
    );
    // The header's row: its title, and here its line, beside the close
    // button, which sits in the middle of the two.
    final header = find.ancestor(of: close, matching: find.byType(Row)).first;
    final gap = tester.getTopLeft(header).dy - tester.getBottomLeft(grabber).dy;

    expect(gap, AppSpacing.space4);
  });
}
