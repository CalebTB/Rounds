// What an event chat opens is read again, not as the chat first held it: a
// friend's claim shows on the bring list a grey line opens, the Add to
// bring list sheet knows what you bring now, and Split it has everyone who
// is going by then. With no connection, what the chat held still shows.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/screen/bring_screen.dart';
import 'package:rounds/features/bring/state/bring_controller.dart';
import 'package:rounds/features/bring/widgets/bring_row.dart';
import 'package:rounds/features/bring/widgets/bring_tile_look.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/split/split_screen.dart';

import '../../support/app_harness.dart';
import '../chat/chat_hold_kit.dart' show holdItem, holdOn;
import 'plan_hold_kit.dart';

final _line = inChat(
  find.text(
    strings.chatMadeBring(strings.chatYou, 'chips'),
    findRichText: true,
  ),
);

/// Sam's chips, their line in the chat, and Ice, open.
PlanWorld _withLine() {
  final plans = PlanWorld();
  plans.bring.slots.addAll([
    plans.bring.slot('chips', 'Chips', minute: 1, claimedBy: sam.id),
    plans.bring.slot('ice', 'Ice', minute: 2),
  ]);
  plans.line(
    plans.say(sam, chips, 10, 0),
    ChatMade.bring,
    'chips',
    sam,
    hour: 10,
    minute: 1,
  );
  return plans;
}

/// [personId] holds [slotId], as claimed on another phone.
void _claimed(PlanWorld plans, String slotId, String? personId) {
  final slots = plans.bring.slots;
  final at = slots.indexWhere((slot) => slot.id == slotId);
  slots[at] = slots[at].claimedAs(personId);
}

BringRow _row(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(BringRow, label));

Future<void> _back(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BringScreen),
      matching: find.byType(TopBarBack),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _split(WidgetTester tester) async {
  await holdOn(tester, paid);
  await tester.tap(holdItem(strings.chatPlanSplit));
  await tester.pumpAndSettle();
}

void _going(PlanWorld plans, List<TestPerson> people) {
  for (final person in people) {
    plans.world.events.putAnswer(plans.eventId, person.id, RsvpResponse.going);
  }
}

void main() {
  group('the bring list a grey line opens', () {
    testWidgets('has what a friend claimed since the chat opened', (
      tester,
    ) async {
      final plans = _withLine();
      await plans.world.open(tester, plans.eventId);
      _claimed(plans, 'ice', riley.id);

      await tester.tap(_line);
      await tester.pumpAndSettle();

      expect(_row(tester, 'Ice').look, BringTileLook.friends);
      expect(_row(tester, 'Ice').name, riley.firstName);
    });

    testWidgets('shows what the chat held while it reads, its tiles where '
        'they were', (tester) async {
      final plans = _withLine();
      await plans.world.open(tester, plans.eventId);
      _claimed(plans, 'ice', riley.id);
      plans.bring.slots.insert(0, plans.bring.slot('pie', 'Pie', minute: 0));
      final hold = plans.bring.hold = Completer<void>();

      await tester.tap(_line);
      await tester.pumpAndSettle();
      List<String> shown() => [
        for (final row in tester.widgetList<BringRow>(find.byType(BringRow)))
          row.label,
      ];
      final before = shown();
      expect(before, hasLength(2));
      expect(_row(tester, 'Ice').look, BringTileLook.stillOpen);

      hold.complete();
      await tester.pumpAndSettle();
      expect(shown(), [...before, 'Pie']);
      expect(_row(tester, 'Ice').look, BringTileLook.friends);
    });

    testWidgets('a claim made while it reads stays', (tester) async {
      final plans = _withLine();
      _claimed(plans, 'chips', null);
      await plans.world.open(tester, plans.eventId);
      final hold = plans.bring.hold = Completer<void>();
      await tester.tap(_line);
      await tester.pumpAndSettle();

      _row(tester, 'Ice').onClaim!();
      await tester.pump();
      expect(_row(tester, 'Ice').look, BringTileLook.yours);
      hold.complete();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(_row(tester, 'Ice').look, BringTileLook.yours);
      }
      await tester.pumpAndSettle();
      expect(_row(tester, 'Ice').look, BringTileLook.yours);
    });

    testWidgets('closed before the read lands, nothing breaks', (tester) async {
      final plans = _withLine();
      await plans.world.open(tester, plans.eventId);
      final hold = plans.bring.hold = Completer<void>();
      await tester.tap(_line);
      await tester.pumpAndSettle();
      await _back(tester);
      hold.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_line, findsOneWidget);
    });

    testWidgets('with no connection it shows what the chat held, and the '
        'line keeps its name', (tester) async {
      final plans = _withLine();
      await plans.world.open(tester, plans.eventId);
      plans.bring.loadError = BringProblem.unreachable;

      await tester.tap(_line);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_row(tester, 'Chips').look, BringTileLook.yours);

      await _back(tester);
      expect(_line, findsOneWidget);
    });

    testWidgets('a line whose list was switched off since loses its name', (
      tester,
    ) async {
      final plans = _withLine();
      await plans.world.open(tester, plans.eventId);
      plans.bring.loadError = BringProblem.off;
      await tester.tap(_line);
      await tester.pumpAndSettle();
      await _back(tester);
      expect(_line, findsNothing);
    });
  });

  testWidgets('Add to bring list knows what you claimed since, so it never '
      'swaps it unasked', (tester) async {
    final plans = _withLine();
    _claimed(plans, 'chips', null);
    await plans.world.open(tester, plans.eventId);
    _claimed(plans, 'ice', sam.id);

    await holdOn(tester, chips);
    await tester.tap(holdItem(strings.chatPlanBring));
    await tester.pumpAndSettle();

    expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
    expect(find.text(strings.chatBringSwap('ice')), findsOneWidget);
  });

  testWidgets('back on the event page, its card has what the list and the '
      'sheet changed', (tester) async {
    final plans = _withLine()..say(riley, 'Can someone grab forks?', 11, 50);
    await plans.world.pump(tester);
    final router = GoRouter.of(tester.element(find.byType(AppTabBar)));
    final event = AppRoutes.eventOn(AppRoutes.home, plans.eventId);
    unawaited(router.push(event));
    await tester.pumpAndSettle();
    unawaited(router.push(AppRoutes.chatOn(AppRoutes.home, plans.eventId)));
    await tester.pumpAndSettle();

    await tester.tap(_line);
    await tester.pumpAndSettle();
    await _back(tester);
    await holdOn(tester, 'Can someone grab forks?');
    await tester.tap(holdItem(strings.chatPlanBring));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.chatBringAdd('forks')));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppTabBar)),
    );
    expect([
      for (final slot
          in container
              .read(shownBringListProvider(plans.eventId))
              .requireValue
              .slots)
        slot.label,
    ], contains('Forks'));
  });

  group('Split it', () {
    testWidgets('has who answered Going since the chat opened', (tester) async {
      final plans = PlanWorld()..say(sam, paid, 11, 40);
      _going(plans, [sam]);
      await plans.world.open(tester, plans.eventId);
      _going(plans, [jordan, riley]);

      await _split(tester);

      expect(find.byType(SplitScreen), findsOneWidget);
      expect(find.text(strings.splitGoing(3).toUpperCase()), findsOneWidget);
    });

    testWidgets('and who joined the group since', (tester) async {
      final plans = PlanWorld(members: [sam, jordan])..say(sam, paid, 11, 40);
      _going(plans, [sam, jordan]);
      await plans.world.open(tester, plans.eventId);
      plans.world.crew.addMember(plans.world.groupId, riley.id);
      _going(plans, [riley]);

      await _split(tester);

      expect(find.text(strings.splitGoing(3).toUpperCase()), findsOneWidget);
    });

    testWidgets('opens with who the chat held when they can\'t be read', (
      tester,
    ) async {
      final plans = PlanWorld()..say(sam, paid, 11, 40);
      _going(plans, [sam, jordan]);
      await plans.world.open(tester, plans.eventId);
      plans.world.events.eventError = const EventsFailure(
        EventsProblem.unreachable,
      );

      await _split(tester);

      expect(find.text(strings.splitGoing(2).toUpperCase()), findsOneWidget);
    });
  });
}
