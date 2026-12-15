// Chat piece 4, Part B: the hold menu's plan group (Done when 1), Add to
// bring list (Done when 2), its grey line (Done when 7) and backing out
// (Done when 8), against Part G's fake server.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/screen/bring_screen.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';
import 'package:rounds/features/chat_plan/made_line_text.dart';
import 'package:rounds/features/chat_plan/plan_hold.dart';
import 'package:rounds/features/chat_plan/plan_starter.dart';

import '../../support/app_harness.dart';
import '../chat/chat_hold_kit.dart' show holdItem, holdOn;
import 'plan_hold_kit.dart';

/// The plan group's words, in the menu's order.
final _all = [
  strings.chatPlanBring,
  strings.chatPlanSplit,
  strings.chatPlanEvent,
  strings.chatPlanPoll,
];

/// Which of [_all] the open hold menu shows.
List<String> _shown() => [
  for (final label in _all)
    if (holdItem(label).evaluate().isNotEmpty) label,
];

/// The "I'm bringing it" switch on the sheet.
final _bringSwitch = find.byType(AppSwitch);

/// Opens the chat with Jordan's ask, Sam's "I'll bring chips" and Riley's
/// "Can someone grab ice?", and holds [words].
Future<PlanWorld> _holding(
  WidgetTester tester,
  String words, {
  bool bringListOn = true,
  bool cancelled = false,
  void Function(PlanWorld plans)? before,
}) async {
  final plans = PlanWorld(bringListOn: bringListOn, cancelled: cancelled);
  plans
    ..say(jordan, snacks, 11, 40)
    ..say(sam, chips, 11, 42)
    ..say(riley, ice, 11, 45);
  before?.call(plans);
  await plans.world.open(tester, plans.eventId);
  await holdOn(tester, words);
  return plans;
}

Future<void> _tapItem(WidgetTester tester, String label) async {
  await tester.tap(holdItem(label));
  await tester.pumpAndSettle();
}

void main() {
  group('Done when 1: the plan group', () {
    testWidgets('your own message shows all four in their own group', (
      tester,
    ) async {
      await _holding(tester, chips);
      expect(_shown(), _all);
      expect(holdItem(strings.chatDelete), findsOneWidget);
    });

    testWidgets("a friend's message has no Split it", (tester) async {
      await _holding(tester, ice);
      expect(_shown(), [
        strings.chatPlanBring,
        strings.chatPlanEvent,
        strings.chatPlanPoll,
      ]);
      expect(holdItem(strings.chatReport), findsOneWidget);
    });

    testWidgets('a chat whose bring list is off has no Add to bring list', (
      tester,
    ) async {
      await _holding(tester, chips, bringListOn: false);
      expect(_shown(), [
        strings.chatPlanSplit,
        strings.chatPlanEvent,
        strings.chatPlanPoll,
      ]);
    });

    testWidgets("a cancelled event's chat shows none", (tester) async {
      await _holding(tester, chips, cancelled: true);
      expect(_shown(), isEmpty);
      expect(holdItem(strings.chatReply), findsOneWidget);
    });

    testWidgets('offline shows none', (tester) async {
      await _holding(
        tester,
        chips,
        before: (plans) => plans.world.online.online = false,
      );
      expect(_shown(), isEmpty);
    });

    testWidgets('only actions whose form is built show', (tester) async {
      await _holding(
        tester,
        chips,
        before: (plans) =>
            plans.world.planReady = (action) => action == PlanAction.bring,
      );
      expect(_shown(), [strings.chatPlanBring]);
    });

    test('the crew chat offers Make an event and Start a date poll', () {
      for (final own in [true, false]) {
        expect(
          PlanHold.offers(
            room: const ChatRoom.group('usuals'),
            own: own,
            online: true,
            event: null,
            ready: (_) => true,
          ),
          [PlanAction.event, PlanAction.poll],
        );
      }
    });

    test("an event's chat whose event isn't read yet offers none", () {
      expect(
        PlanHold.offers(
          room: const ChatRoom.event('friendsgiving'),
          own: true,
          online: true,
          event: null,
          ready: (_) => true,
        ),
        isEmpty,
      );
    });
  });

  group('Done when 2: Add to bring list', () {
    testWidgets('your "I\'ll bring chips" adds Chips, claimed by you', (
      tester,
    ) async {
      final plans = await _holding(tester, chips);
      await _tapItem(tester, strings.chatPlanBring);

      expect(find.text(strings.chatBringTitle), findsOneWidget);
      expect(find.text(strings.chatBringFromYours(chips)), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is EditableText && widget.controller.text == 'Chips',
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppSwitch>(_bringSwitch).value, isTrue);
      expect(find.text(strings.chatBringWillShow('chips')), findsOneWidget);
      expect(find.text(strings.chatBringFoot('Friendsgiving')), findsOneWidget);

      await tester.tap(find.text(strings.chatBringAdd('chips')));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatBringTitle), findsNothing);
      expect(plans.plan.brings.single.bringIt, isTrue);
      final item = plans.bring.slots.single;
      expect(item.label, 'Chips');
      expect(item.claimedBy, sam.id);
      expect(
        find.text(
          strings.chatMadeBring(strings.chatYou, 'chips'),
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('already bringing rolls, the switch starts off and swaps', (
      tester,
    ) async {
      final plans = await _holding(
        tester,
        chips,
        before: (plans) => plans.bring.slots.add(
          plans.bring.slot('rolls', 'Rolls', minute: 1, claimedBy: sam.id),
        ),
      );
      await _tapItem(tester, strings.chatPlanBring);

      expect(tester.widget<AppSwitch>(_bringSwitch).value, isFalse);
      expect(find.text(strings.chatBringSwap('rolls')), findsOneWidget);

      await tester.tap(_bringSwitch);
      await tester.pumpAndSettle();
      expect(
        find.text(strings.chatBringSwapOn('chips', 'rolls')),
        findsOneWidget,
      );
      await tester.tap(find.text(strings.chatBringAdd('chips')));
      await tester.pumpAndSettle();

      final rolls = plans.bring.slots.firstWhere((s) => s.label == 'Rolls');
      final chipsItem = plans.bring.slots.firstWhere((s) => s.label == 'Chips');
      expect(rolls.isOpen, isTrue);
      expect(chipsItem.claimedBy, sam.id);
    });

    testWidgets("a friend's \"Can someone grab ice?\" goes on open", (
      tester,
    ) async {
      final plans = await _holding(tester, ice);
      await _tapItem(tester, strings.chatPlanBring);

      expect(
        find.text(strings.chatBringFromTheirs(riley.firstName, ice)),
        findsOneWidget,
      );
      expect(_bringSwitch, findsNothing);
      expect(find.text(strings.chatBringOpenNote), findsOneWidget);

      await tester.tap(find.text(strings.chatBringAdd('ice')));
      await tester.pumpAndSettle();

      expect(plans.plan.brings.single.bringIt, isFalse);
      expect(plans.bring.slots.single.label, 'Ice');
      expect(plans.bring.slots.single.isOpen, isTrue);
    });

    testWidgets('a problem says so and the sheet stays', (tester) async {
      final plans = await _holding(tester, chips);
      await _tapItem(tester, strings.chatPlanBring);
      plans.plan.failure = const ChatPlanFailure(ChatPlanProblem.tooManyItems);

      await tester.tap(find.text(strings.chatBringAdd('chips')));
      await tester.pumpAndSettle();

      expect(find.text(strings.bringFull), findsOneWidget);
      expect(find.text(strings.chatBringTitle), findsOneWidget);
      expect(plans.plan.lines, isEmpty);
    });
  });

  group('Done when 7: the grey line', () {
    testWidgets('sits right under the message and opens the bring list', (
      tester,
    ) async {
      final plans = await _holding(tester, chips);
      await _tapItem(tester, strings.chatPlanBring);
      await tester.tap(find.text(strings.chatBringAdd('chips')));
      await tester.pumpAndSettle();

      final line = find.byType(MadeLineText);
      final message = find.text(chips);
      final later = find.text(ice);
      expect(
        tester.getTopLeft(line).dy,
        greaterThan(tester.getBottomLeft(message).dy),
      );
      expect(
        tester.getTopLeft(line).dy,
        lessThan(tester.getTopLeft(later).dy),
        reason: "Riley's message came after, but the line stays with its own",
      );

      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.byType(BringScreen), findsOneWidget);
      expect(plans.plan.lines, hasLength(1));
    });
  });

  group('Done when 8: nothing without a tap', () {
    testWidgets('backing out of the sheet makes nothing and writes no line', (
      tester,
    ) async {
      final plans = await _holding(tester, chips);
      await _tapItem(tester, strings.chatPlanBring);
      await tester.tapAt(const Offset(20, 80));
      await tester.pumpAndSettle();

      expect(find.text(strings.chatBringTitle), findsNothing);
      expect(plans.plan.brings, isEmpty);
      expect(plans.bring.slots, isEmpty);
      expect(find.byType(MadeLineText), findsNothing);
    });
  });
}
