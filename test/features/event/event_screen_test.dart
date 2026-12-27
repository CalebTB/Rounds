// Event detail (MvpEvent) and the host's More menu (MvpEventMenu): the
// page inside the tab it was opened from, its lines, More for the host
// only (Done-when: "Only the person who made the event sees Edit"), and
// its states: loading, couldn't load and not found.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/event_skeleton.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../core/navigation/invite_route_test.dart' show currentTab;
import '../../support/app_harness.dart';
import 'event_test_kit.dart';

Finder backReading(String tab) =>
    find.descendant(of: find.byType(TopBarBack), matching: find.text(tab));

void main() {
  group('the page', () {
    testWidgets('shows MvpEvent\'s lines: the title, the day and start, '
        'where, the host and the note', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      expect(onEvent(find.text('Friendsgiving')), findsOneWidget);
      expect(onEvent(find.text('Sat, Nov 28 · 5 PM')), findsOneWidget);
      expect(onEvent(find.text('Jordan’s place')), findsOneWidget);
      expect(
        onEvent(find.text('214 Maple Street, Springfield')),
        findsOneWidget,
      );
      expect(
        onEvent(find.text(strings.eventHostedBy('Jordan'))),
        findsOneWidget,
      );
      expect(
        onEvent(find.text('“Doors at 5, food around 6.”')),
        findsOneWidget,
      );
      expect(onEvent(find.text(strings.eventWhosComing)), findsOneWidget);
      expect(counts(0, 0, 7), findsOneWidget);
      // Sprint 5 adds Directions and See all; Bringing anyone? waits for
      // Going. Sprint 9 adds the Chat card. The Bring list shows only with
      // its switch on (Sprint 12), and Costs only once there is a cost.
      expect(onEvent(find.text(strings.eventDirections)), findsOneWidget);
      expect(onEvent(find.text(strings.eventSeeAll)), findsOneWidget);
      expect(onEvent(find.text(strings.chatCardTitle)), findsOneWidget);
      for (final words in ['Bringing anyone?', 'Bring list', 'Costs']) {
        expect(onEvent(find.text(words)), findsNothing, reason: words);
      }
    });

    testWidgets('with nobody going the counts start at the left; beside '
        'faces they sit at the end', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      final heading = tester.getTopLeft(
        onEvent(find.text(strings.eventWhosComing)),
      );
      expect(tester.getTopLeft(counts(0, 0, 7)).dx, heading.dx);

      await answer(tester, strings.eventRsvpGoing);
      final card = tester.getRect(
        find.ancestor(of: counts(1, 0, 6), matching: find.byType(Wrap)),
      );
      expect(
        tester.getTopRight(counts(1, 0, 6)).dx,
        moreOrLessEquals(card.right),
      );
    });

    testWidgets('the title is the page\'s heading, in title-1', (tester) async {
      final semantics = tester.ensureSemantics();
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      final title = tester.widget<Text>(onEvent(find.text('Friendsgiving')));
      expect(title.style?.fontSize, AppTextStyles.title1.fontSize);
      expect(
        tester.getSemantics(onEvent(find.text('Friendsgiving'))),
        isSemantics(isHeader: true, label: 'Friendsgiving'),
      );
      semantics.dispose();
    });

    testWidgets('a day with no time reads the day alone', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving(
        start: const StartsOn(CalendarDay(2026, 12, 19)),
      );
      await world.pump(tester);
      await openEvent(tester, id);
      expect(onEvent(find.text('Sat, Dec 19')), findsOneWidget);
    });

    testWidgets('where shows what the event has, and nothing with neither a '
        'place nor an address', (tester) async {
      final world = EventWorld(alex);
      final placeOnly = world.friendsgiving(address: null);
      final addressOnly = world.friendsgiving(placeName: null);
      final nowhere = world.friendsgiving(
        placeName: null,
        address: null,
        note: null,
      );
      await world.pump(tester);

      await openEvent(tester, placeOnly);
      expect(onEvent(find.text('Jordan’s place')), findsOneWidget);
      expect(
        onEvent(find.byWidgetPredicate(_isIcon(AppIcons.place))),
        findsOne,
      );

      await openEvent(tester, addressOnly);
      expect(
        onEvent(find.text('214 Maple Street, Springfield')),
        findsOneWidget,
      );
      // On its own the address is the line's main words.
      expect(
        tester
            .widget<Text>(onEvent(find.text('214 Maple Street, Springfield')))
            .style
            ?.fontSize,
        AppTextStyles.callout.fontSize,
      );

      await openEvent(tester, nowhere);
      expect(
        onEvent(find.byWidgetPredicate(_isIcon(AppIcons.place))),
        findsNothing,
      );
      expect(onEvent(find.textContaining('“')), findsNothing);
    });

    testWidgets('a place with no address is plain text: nothing to tap and '
        'no Directions', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving(address: null);
      await world.pump(tester);
      await openEvent(tester, id);
      expect(
        find.ancestor(
          of: onEvent(find.text('Jordan’s place')),
          matching: find.byType(Pressable),
        ),
        findsNothing,
      );
      expect(onEvent(find.text(strings.eventDirections)), findsNothing);
    });
  });

  group('inside the tab it was opened from', () {
    testWidgets('from Events: the tab bar stays, back reads Events and goes '
        'back to it', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await tester.tap(tabBarLabel(strings.tabEvents));
      await tester.pumpAndSettle();

      await openEvent(tester, id);
      expect(find.byType(EventScreen).hitTestable(), findsOneWidget);
      expect(find.byType(AppTabBar), findsOneWidget);
      expect(currentTab(tester), 1);
      expect(backReading(strings.tabEvents), findsOneWidget);

      await tester.tap(find.byType(TopBarBack));
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsNothing);
      expect(find.byType(EventsScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('from Home: back reads Home and goes back to it', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);

      await openEvent(tester, id, tab: AppRoutes.home);
      expect(find.byType(EventScreen).hitTestable(), findsOneWidget);
      expect(currentTab(tester), 0);
      expect(backReading(strings.tabHome), findsOneWidget);

      await tester.tap(find.byType(TopBarBack));
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsNothing);
      expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('opened over its tab, as a card\'s container transform '
        'does, back still reads that tab and closes it', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await tester.tap(tabBarLabel(strings.tabEvents));
      await tester.pumpAndSettle();

      unawaited(
        Navigator.of(tester.element(find.byType(EventsScreen))).push(
          MaterialPageRoute<void>(
            builder: (_) => EventScreen(eventId: id, opening: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(backReading(strings.tabEvents), findsOneWidget);
      expect(find.byType(AppTabBar), findsOneWidget);

      await tester.tap(find.byType(TopBarBack));
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsNothing);
      expect(find.byType(EventsScreen).hitTestable(), findsOneWidget);
    });
  });

  group('More', () {
    testWidgets('a member\'s More has Copy invite link (Sprint 13), Add to '
        'calendar, then Add expense (Sprint 10), under "Sat, Nov 28 · Hosted '
        'by Jordan"', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      expect(moreButton, findsOneWidget);

      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      final sheet = find.byType(AppSheetPanel);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Sat, Nov 28 · Hosted by Jordan'),
        ),
        findsOneWidget,
      );
      final actions = tester.widget<AppSheetActions>(
        find.byType(AppSheetActions),
      );
      expect(
        [for (final action in actions.actions) action.label],
        [
          strings.eventMenuCopyInviteLink,
          strings.eventMenuAddToCalendar,
          strings.costsMenuAddExpense,
        ],
      );
      expect(actions.actions.first.icon, AppIcons.link);
      expect(actions.actions[1].icon, AppIcons.calendar);
      expect(actions.actions.last.icon, AppIcons.money);
      expect(actions.actions.last.destructive, isFalse);
    });

    testWidgets('the host sees More; its sheet has the title, "Sat, Nov 28 · '
        'You\'re hosting", Edit event, Event cover (photos-2), Copy invite '
        'link, Add to calendar, '
        'Add expense, then Cancel event in danger', (tester) async {
      final semantics = tester.ensureSemantics();
      final world = EventWorld(jordan);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      expect(moreButton, findsOneWidget);
      expect(onEvent(find.text(strings.eventYoureHosting)), findsOneWidget);
      expect(onEvent(find.text(strings.eventHostedBy('Jordan'))), findsNothing);

      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      final sheet = find.byType(AppSheetPanel);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Friendsgiving')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Sat, Nov 28 · You’re hosting'),
        ),
        findsOneWidget,
      );
      final actions = tester.widget<AppSheetActions>(
        find.byType(AppSheetActions),
      );
      expect(
        [for (final action in actions.actions) action.label],
        [
          strings.eventMenuEdit,
          strings.eventCoverTitle,
          strings.eventMenuCopyInviteLink,
          strings.eventMenuAddToCalendar,
          strings.costsMenuAddExpense,
          strings.eventCancel,
        ],
      );
      expect(actions.actions[1].icon, AppIcons.photo);
      expect(actions.actions[2].icon, AppIcons.link);
      expect(actions.actions[4].icon, AppIcons.money);
      expect(actions.actions[4].destructive, isFalse);
      expect(actions.actions.first.icon, AppIcons.edit);
      expect(actions.actions.first.destructive, isFalse);
      expect(actions.actions.last.icon, AppIcons.close);
      expect(actions.actions.last.destructive, isTrue);
      // Sprint 13's, in the board's place and words.
      expect(find.text('Copy invite link'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('Edit event closes the sheet and opens the edit form\'s '
        'place', (tester) async {
      final world = EventWorld(jordan);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      final router = GoRouter.of(tester.element(find.byType(EventScreen)));
      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.eventMenuEdit));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheetPanel), findsNothing);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        AppRoutes.editEvent(id),
      );
    });

    testWidgets('the sheet closes with its close button, leaving the page', (
      tester,
    ) async {
      final world = EventWorld(jordan);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(strings.sheetClose));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheetPanel), findsNothing);
      expect(find.byType(EventScreen).hitTestable(), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('the first load shows the skeleton after the quiet wait, '
        'then the page', (tester) async {
      final semantics = tester.ensureSemantics();
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      world.events.eventHold = Completer();
      await openEvent(tester, id, settle: false);

      expect(onEvent(find.byType(EventSkeleton)), findsOneWidget);
      expect(_skeletonShown(tester), isFalse, reason: 'quiet at first');
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump(AppDurations.durationBase);
      expect(_skeletonShown(tester), isTrue);
      expect(onEvent(find.text('Friendsgiving')), findsNothing);
      expect(onEvent(find.bySemanticsLabel(strings.loadingLabel)), findsOne);

      world.events.eventHold!.complete();
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(EventSkeleton)), findsNothing);
      expect(onEvent(find.text('Friendsgiving')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a load that fails shows the error state; Try again loads '
        'the page', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      world.events.eventError = const EventsFailure(EventsProblem.unreachable);
      await world.pump(tester);
      await openEvent(tester, id);

      expect(onEvent(find.text(strings.eventLoadFailedTitle)), findsOneWidget);
      expect(
        onEvent(find.text(strings.eventLoadFailedMessage)),
        findsOneWidget,
      );
      expect(pageButton(strings.errorStateTryAgain), findsOneWidget);

      world.events.eventError = null;
      await tester.tap(pageButton(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(onEvent(find.byType(ErrorState)), findsNothing);
      expect(onEvent(find.text('Friendsgiving')), findsOneWidget);
    });

    testWidgets('a load that runs past 10 seconds gives way to Try again', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      world.events.eventHold = Completer();
      await openEvent(tester, id, settle: false);
      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pump(AppDurations.durationBase);
      expect(onEvent(find.text(strings.eventLoadFailedTitle)), findsOneWidget);

      world.events.eventHold!.complete();
      await tester.pumpAndSettle();
      expect(onEvent(find.text('Friendsgiving')), findsOneWidget);
    });

    testWidgets('the group failing to load shows the error state too', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      world.crew.groupError = Exception('offline');
      await world.pump(tester);
      await openEvent(tester, id);
      expect(onEvent(find.text(strings.eventLoadFailedTitle)), findsOneWidget);
    });

    testWidgets('an event that isn\'t there says so and offers the way back '
        'instead of Try again', (tester) async {
      final world = EventWorld(alex);
      await world.pump(tester);
      await tester.tap(tabBarLabel(strings.tabEvents));
      await tester.pumpAndSettle();
      await openEvent(tester, 'no-such-event');

      expect(onEvent(find.text(strings.eventNotFoundTitle)), findsOneWidget);
      expect(onEvent(find.text(strings.eventNotFoundMessage)), findsOneWidget);
      expect(onEvent(find.text(strings.errorStateTryAgain)), findsNothing);
      final back = pageButton(strings.eventNotFoundBack(strings.tabEvents));
      expect(back, findsOneWidget);

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsNothing);
      expect(find.byType(EventsScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('an event in a group you\'re not in reads as not there', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final elsewhere = world.crew.addGroup(name: 'Others', members: [sam.id]);
      final theirs = world.events.addEvent(
        groupId: elsewhere,
        creatorId: sam.id,
        title: 'Not yours',
        start: const StartsOn(CalendarDay(2026, 12, 1)),
      );
      await world.pump(tester);
      await openEvent(tester, theirs, tab: AppRoutes.home);
      expect(onEvent(find.text('Not yours')), findsNothing);
      expect(onEvent(find.text(strings.eventNotFoundTitle)), findsOneWidget);
      expect(
        pageButton(strings.eventNotFoundBack(strings.tabHome)),
        findsOneWidget,
      );
    });

    testWidgets('a failed pull down keeps the page and says so in a toast', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      world.events.eventError = const EventsFailure(EventsProblem.unreachable);
      await pullDown(tester);
      await tester.pumpAndSettle();
      expect(find.text(strings.refreshFailed).hitTestable(), findsOneWidget);
      expect(onEvent(find.text('Friendsgiving')), findsOneWidget);
      expect(onEvent(find.byType(ErrorState)), findsNothing);
    });
  });
}

bool Function(Widget) _isIcon(AppIcons icon) =>
    (widget) => widget is AppIcon && widget.icon == icon;

/// Whether the skeleton shows: its quiet start has let it through.
bool _skeletonShown(WidgetTester tester) => tester
    .widget<Visibility>(
      find
          .descendant(
            of: onEvent(find.byType(QuietStart)),
            matching: find.byType(Visibility),
          )
          .first,
    )
    .visible;
