// search-1 Done when 3 to 5, and Decided 14 and 18: a group without
// Rounds+ has no search, no glass and nothing in its place; in two groups
// only the one with Rounds+ has it; it appears when Rounds+ starts without
// closing the app, popping in once (Motion 76), and goes when it ends.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/new_event_button.dart';

import '../../support/app_harness.dart';
import '../../support/memory_group_plus.dart';
import '../groups/selector/selector_world.dart' show inMenu, openMenu;
import '../poll/poll_motion_test.dart' show reduceMotion;
import 'search_test_kit.dart';

/// Something on the Events tab.
Finder onEvents(Finder finder) =>
    find.descendant(of: find.byType(EventsScreen), matching: finder);

/// The glass's pop, when it has one.
final Finder pop = find.descendant(
  of: glass,
  matching: find.byType(ScaleTransition),
);

void main() {
  testWidgets('a group with Rounds+ has the glass before the +', (
    tester,
  ) async {
    await SearchWorld().openEvents(tester);

    expect(glass, findsOneWidget);
    expect(find.bySemanticsLabel(strings.searchGlass), findsOneWidget);
    expect(
      tester.getCenter(glass).dx,
      lessThan(tester.getCenter(onEvents(find.byType(NewEventButton))).dx),
    );
    // It was there when the tab opened: no pop.
    expect(pop, findsNothing);
  });

  testWidgets(
    'a group without Rounds+ has no glass, no gap and no word of search',
    (tester) async {
      await SearchWorld(plus: false).openEvents(tester);

      expect(glass, findsNothing);
      expect(find.bySemanticsLabel(strings.searchGlass), findsNothing);
      for (final icon in [AppIcons.search, AppIcons.lock]) {
        expect(
          onEvents(
            find.byWidgetPredicate((w) => w is AppIcon && w.icon == icon),
          ),
          findsNothing,
        );
      }
      // The top bar holds what it always has, the + and the avatar, the
      // title as wide as before search existed.
      expect(onEvents(find.byType(AppIconButton)), findsOneWidget);
      final title = tester.getRect(onEvents(find.text(strings.tabEvents)));
      final plusAt = tester.getRect(onEvents(find.byType(NewEventButton)));

      // With Rounds+ the + stays where it is and the glass takes its own
      // place before it.
      await SearchWorld().openEvents(tester);
      expect(tester.getRect(onEvents(find.byType(NewEventButton))), plusAt);
      expect(
        tester.getRect(onEvents(find.text(strings.tabEvents))).left,
        title.left,
      );
    },
  );

  testWidgets('in two groups, only the one with Rounds+ has the glass', (
    tester,
  ) async {
    final world = SearchWorld(moreGroups: true);
    await world.openEvents(tester);
    expect(glass, findsOneWidget);

    await openMenu(tester);
    await tester.tap(inMenu(find.text('Work Friends')));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();

    expect(glass, findsNothing);
    expect(find.bySemanticsLabel(strings.searchGlass), findsNothing);

    await openMenu(tester);
    await tester.tap(inMenu(find.text('The Usuals')));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();

    expect(glass, findsOneWidget);
  });

  testWidgets(
    'the glass pops in when Rounds+ starts, without closing the app',
    (tester) async {
      final world = SearchWorld(plus: false);
      await world.openEvents(tester);
      expect(glass, findsNothing);

      world.setPlus(true);
      await tester.pump();
      await tester.pump();

      expect(glass, findsOneWidget);
      expect(pop, findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.widget<ScaleTransition>(pop).scale.value, 1);

      // And it opens search.
      await tester.tap(glass);
      await tester.pumpAndSettle();
      expect(searchPage, findsOneWidget);
    },
  );

  testWidgets('with Reduce Motion on the glass fades in instead', (
    tester,
  ) async {
    reduceMotion(tester);
    final world = SearchWorld(plus: false);
    await world.openEvents(tester);

    world.setPlus(true);
    await tester.pump();
    await tester.pump();

    expect(glass, findsOneWidget);
    expect(pop, findsNothing);
    expect(
      find.descendant(of: glass, matching: find.byType(FadeTransition)),
      findsWidgets,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('the glass is simply gone when Rounds+ ends', (tester) async {
    final world = SearchWorld();
    await world.openEvents(tester);
    expect(glass, findsOneWidget);

    world.setPlus(false);
    await tester.pumpAndSettle();

    expect(glass, findsNothing);
    expect(onEvents(find.byType(AppIconButton)), findsOneWidget);
  });

  testWidgets(
    'a phone that remembers Rounds+ shows the glass at once, with no pop',
    (tester) async {
      final world = SearchWorld();
      world.remembered.kept[MemoryGroupPlus.keyFor(
            world.board.auth.current!.id,
            world.groupId,
          )] =
          true;
      // The server is slow: only what the phone remembers is known.
      world.limits.hold = Completer<void>();
      await world.openEvents(tester);

      expect(glass, findsOneWidget);
      expect(pop, findsNothing);

      world.limits.hold!.complete();
      await tester.pumpAndSettle();
      expect(glass, findsOneWidget);
      expect(pop, findsNothing);
    },
  );

  testWidgets('a phone that does not know yet shows the free look', (
    tester,
  ) async {
    final world = SearchWorld();
    world.limits.hold = Completer<void>();
    await world.openEvents(tester);

    expect(glass, findsNothing);

    // The first answer is a yes: the glass is there, and that is no start
    // of Rounds+, so nothing pops.
    world.limits.hold!.complete();
    await tester.pumpAndSettle();
    expect(glass, findsOneWidget);
    expect(pop, findsNothing);
  });
}
