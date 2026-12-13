// One-offs in the group selector (Sprint 17; V2SelectorOpen, V2OneOffInside):
// listed by name under the groups, under their own heading, an Over one
// marked; picking one switches into it, with its own four tabs and no +;
// the last pick is kept apart from the group, so a launch reopens it; and
// someone with a one-off and no group lands inside it with the selector.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/events/new_event_button.dart';
import 'package:rounds/features/groups/selector/group_selector_menu.dart';
import 'package:rounds/features/groups/selector/one_off_mark.dart';
import 'package:rounds/features/groups/selector/one_off_selector_row.dart';
import 'package:rounds/features/one_offs/one_off.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  Finder inMenu(Finder finder) =>
      find.descendant(of: find.byType(GroupSelectorMenu), matching: finder);

  testWidgets('the menu lists the one-offs by name under the groups, the one '
      'that\'s over marked Over', (tester) async {
    final world = OneOffWorld();
    await world.pump(tester);
    await tester.tap(pill);
    await tester.pumpAndSettle();
    final heading = inMenu(
      find.text(strings.groupSelectorOneOffs.toUpperCase()),
    );
    expect(heading, findsOneWidget);
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getTopLeft(inMenu(find.text('The Usuals'))).dy),
    );
    final rows = tester
        .widgetList<OneOffSelectorRow>(find.byType(OneOffSelectorRow))
        .toList();
    expect(
      [for (final row in rows) row.oneOff.title],
      ['Game night at mine', 'Maya’s housewarming', 'Sam’s 30th'],
    );
    expect(inMenu(find.textContaining('Over · ')), findsOneWidget);
    expect(
      inMenu(find.text(strings.groupSelectorOneOffHosting('Tue, Dec 1'))),
      findsOneWidget,
    );
    expect(inMenu(find.text('Sat, Dec 5')), findsOneWidget);
  });

  testWidgets('picking a one-off switches into it: Event, Guests and Money, '
      'no Settings tab and no +', (tester) async {
    final world = OneOffWorld();
    await world.pump(tester);
    await pickInMenu(tester, 'Maya’s housewarming');
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    for (final label in [
      strings.oneOffTabEvent,
      strings.oneOffTabGuests,
      strings.tabMoney,
    ]) {
      expect(tabLabelled(label), findsOneWidget, reason: label);
    }
    expect(tabLabelled('Settings'), findsNothing);
    expect(tabLabelled(strings.tabHome), findsNothing);
    expect(find.byType(NewEventButton), findsNothing);
    expect(
      find.descendant(of: pill, matching: find.text('Maya’s housewarming')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: pill, matching: find.byType(OneOffMark)),
      findsOneWidget,
    );
    expect(world.lastGroup.oneOffs[sam.id], world.housewarming);
    expect(world.lastGroup.groups[sam.id], world.usuals);
  });

  testWidgets('picking the group from inside a one-off brings its tabs back '
      'and forgets the one-off', (tester) async {
    final world = OneOffWorld();
    await world.pump(tester);
    await pickInMenu(tester, 'Sam’s 30th');
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    await pickInMenu(tester, 'The Usuals');
    expect(locationOf(tester), AppRoutes.home);
    expect(tabLabelled(strings.tabHome), findsOneWidget);
    expect(world.lastGroup.oneOffs[sam.id], isNull);
  });

  testWidgets('a launch reopens the one-off picked last', (tester) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = world.birthday;
    await world.pump(tester);
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    expect(
      find.descendant(of: pill, matching: find.text('Sam’s 30th')),
      findsOneWidget,
    );
  });

  testWidgets('a one-off picked last that is gone opens the group', (
    tester,
  ) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = 'gone';
    await world.pump(tester);
    expect(locationOf(tester), AppRoutes.home);
  });

  testWidgets('with a one-off and no group, the app opens inside it, with '
      'the selector', (tester) async {
    final world = OneOffWorld(inGroup: false);
    await world.pump(tester);
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    expect(pill, findsOneWidget);
  });

  testWidgets('the menu holds on the smallest phone at the largest text', (
    tester,
  ) async {
    final world = OneOffWorld();
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long name and a long "invited you" line keep to one line '
      'each on a 320 phone at the largest text', (tester) async {
    const title = 'Maya and Theo’s housewarming and rooftop dinner party';
    const host = 'Maximiliana Montgomery-Wellington';
    final world = OneOffWorld();
    world.oneOffs.oneOffs[sam.id] = [
      for (final one in world.oneOffs.oneOffs[sam.id]!)
        one.eventId == world.housewarming
            ? OneOff(
                eventId: one.eventId,
                title: title,
                startsAt: one.startsAt,
                endsAt: one.endsAt,
                timeZone: one.timeZone,
                muted: one.muted,
                isHost: false,
                hostName: host,
              )
            : one,
    ];
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final text in [
      title,
      strings.groupSelectorOneOffInvited('Sat, Dec 5', host),
    ]) {
      final shown = inMenu(find.text(text));
      await tester.ensureVisible(shown);
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(shown);
      expect(paragraph.maxLines, 1, reason: text);
      expect(paragraph.didExceedMaxLines, isTrue, reason: text);
    }
    expect(tester.takeException(), isNull);
  });
}
