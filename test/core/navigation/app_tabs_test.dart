import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_tabs.dart';
import 'package:rounds/core/widgets/brand/brand_lockup.dart';
import 'package:rounds/core/widgets/tab_bar/tab_bar_tab.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/reachable.dart';

/// A line only each tab shows, in tab order: Home's Get started heading,
/// Events' empty state title, and Crew's Members heading.
final tabLines = [
  strings.homeNewGetStarted,
  strings.eventsEmptyTitle,
  strings.crewMembersHeading,
];

/// Checks the tab at [current] is the one shown and the one the tab bar
/// marks, and that the others are hidden and can't be tapped.
void expectCurrentTab(WidgetTester tester, int current) {
  for (var i = 0; i < tabLines.length; i++) {
    final title = find.text(tabLines[i]);
    if (i == current) {
      expect(title.hitTestable(), findsOneWidget);
      expect(paintedOpacity(tester, title), 1);
    } else {
      expect(title.hitTestable(), findsNothing);
      // A tab not opened yet isn't built at all.
      if (title.evaluate().isNotEmpty) {
        expect(paintedOpacity(tester, title), 0);
      }
    }
  }
  final tabs = find.byType(TabBarTab);
  for (var i = 0; i < appTabs.length; i++) {
    expect(
      tester.getSemantics(tabs.at(i)),
      isSemantics(isSelected: i == current),
      reason: 'tab $i should ${i == current ? '' : 'not '}be marked current',
    );
  }
}

void main() {
  testWidgets('signed in, the app opens on Home and the three tabs switch', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));

    // Home: the lockup in its top bar, and its Get started.
    expect(find.byType(BrandLockup).hitTestable(), findsOneWidget);
    expectCurrentTab(tester, 0);

    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    expect(topBarText(strings.tabEvents).hitTestable(), findsOneWidget);
    expect(
      find.text(strings.eventsEmptyMessage('The Usuals')).hitTestable(),
      findsOneWidget,
    );
    expectCurrentTab(tester, 1);

    await tester.tap(tabBarLabel(strings.tabCrew));
    await tester.pumpAndSettle();
    expect(topBarText(strings.tabCrew).hitTestable(), findsOneWidget);
    // Everyone is in the one group, so its card counts all seven.
    expect(
      find.text(strings.crewMemberCount(testPeople.length)).hitTestable(),
      findsOneWidget,
    );
    expectCurrentTab(tester, 2);

    // And back: Home is still there, as it was.
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();
    expect(find.byType(BrandLockup).hitTestable(), findsOneWidget);
    expectCurrentTab(tester, 0);
    semantics.dispose();
  });

  testWidgets('the tab bar shows the tabs in appTabs, in order, named as in '
      'docs/names.json', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));

    final tabs = tester.widgetList<TabBarTab>(find.byType(TabBarTab)).toList();
    final shown = tabs.map((tab) => tab.item.label).toList();
    final xs = [
      for (var i = 0; i < tabs.length; i++)
        tester.getCenter(find.byType(TabBarTab).at(i)).dx,
    ];
    expect(xs, orderedEquals([...xs]..sort()), reason: 'left to right');

    expect(shown, [for (final tab in appTabs) tab.label(strings)]);

    final names =
        jsonDecode(File('docs/names.json').readAsStringSync())
            as Map<String, dynamic>;
    // Money joins appTabs in its own sprint; then this line goes.
    final planned = [
      for (final tab in names['tabs'] as List)
        if (tab != 'Money') tab as String,
    ];
    expect(shown, planned);
  });
}
