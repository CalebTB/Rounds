// Chat piece 6, Part A · the chips (V2ChatSuggest, V2ChatSuggestMore,
// Motion 44). Done when 1 to 4: each kind of plan offers its chip under
// the sender's own message; two at most, in the message's order; using
// one leaves the other; Not now or another message clears them; each
// opens the hold menu's form; a message with no plan, a friend's, one
// still sending, and the crew chat's bring list and costs offer none.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/plan_landings.dart';
import 'package:rounds/features/chat_plan/plan_starter.dart';
import 'package:rounds/features/chat_suggest/suggest_slot.dart';

import '../../support/app_harness.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'suggest_kit.dart';

void main() {
  group('Done when 1: each kind of plan offers its chip', () {
    for (final (words, label, crew) in [
      ('I’ll bring chips', strings.chatPlanBring, false),
      ('I paid \$40 for ice and drinks', strings.chatPlanSplit, false),
      ('Game night, Fri or Sat?', strings.chatPlanPoll, true),
      ('Leftovers lunch Sunday at 1?', strings.chatSuggestEvent, true),
    ]) {
      testWidgets('"$words" offers $label, with Not now', (tester) async {
        final world = ChatWorld(sam);
        final id = friendsgivingWithBring(world);
        if (crew) {
          await openCrewWithStarts(tester, world, FakeSuggestStarts());
        } else {
          await openWithStarts(tester, world, id, FakeSuggestStarts());
        }

        await send(tester, world, words);
        expect(chip(label), findsOneWidget);
        expect(notNow(), findsOneWidget);
        expect(
          inChat(find.bySemanticsLabel(strings.chatSuggestOnlyYou)),
          findsOneWidget,
        );
      });
    }

    testWidgets('a friend\'s phone shows no chip for the same message, and '
        'neither does this phone once the chat is opened again', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      world.say(id, jordan, 'I’ll bring chips', central(11, 28, 11, 42));
      world.say(id, sam, 'I paid \$40 for ice', central(11, 28, 11, 43));
      await openWithStarts(tester, world, id, FakeSuggestStarts());

      // Jordan's message, and Sam's own sent before the chat opened.
      expect(chip(strings.chatPlanBring), findsNothing);
      expect(chip(strings.chatPlanSplit), findsNothing);
      expect(notNow(), findsNothing);
    });
  });

  group('Done when 2: two at most, and when they go', () {
    const both = 'Grabbed ice and drinks, \$40. I’ll bring chips too';

    testWidgets('both chips, in the message\'s order', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());

      await send(tester, world, both);
      final split = tester.getTopLeft(chip(strings.chatPlanSplit));
      final bring = tester.getTopLeft(chip(strings.chatPlanBring));
      // In reading order: Split it first, Add to bring list after it, on
      // its line or the next (the test font is wide, so they wrap).
      expect(
        split.dy < bring.dy || (split.dy == bring.dy && split.dx < bring.dx),
        isTrue,
      );
    });

    testWidgets('using one leaves the other, and lands the plan', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      final starts = FakeSuggestStarts();
      await openWithStarts(tester, world, id, starts);
      await send(tester, world, both);
      final landings = ProviderScope.containerOf(
        tester.element(find.byType(SuggestSlot).last),
      ).read(planLandingsProvider);
      final landed = <String>[];
      final source = world.chat.messagesIn(id).last.id;
      landings.addListener(() {
        if (landings.takeLine(source)) landed.add(source);
      });

      await tester.tap(chip(strings.chatPlanBring));
      await tester.pumpAndSettle();
      expect(starts.opened.single.$1, PlanAction.bring);
      expect(landed, [source]);
      expect(chip(strings.chatPlanBring), findsNothing);
      expect(chip(strings.chatPlanSplit), findsOneWidget);
      expect(notNow(), findsOneWidget);
    });

    testWidgets('backing out of the form leaves the chip', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      final starts = FakeSuggestStarts()..made = false;
      await openWithStarts(tester, world, id, starts);
      await send(tester, world, both);

      await tester.tap(chip(strings.chatPlanSplit));
      await tester.pumpAndSettle();
      expect(starts.opened, hasLength(1));
      expect(chip(strings.chatPlanSplit), findsOneWidget);
    });

    testWidgets('Not now clears both', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      await send(tester, world, both);

      await tester.tap(notNow());
      await tester.pumpAndSettle();
      expect(chip(strings.chatPlanSplit), findsNothing);
      expect(chip(strings.chatPlanBring), findsNothing);
      expect(notNow(), findsNothing);
    });

    testWidgets('a plan made from the message through the hold menu clears '
        'them (Caleb, Dec 15)', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      await send(tester, world, both);
      expect(chip(strings.chatPlanSplit), findsOneWidget);

      // What the hold menu does once its form makes the plan.
      ProviderScope.containerOf(
        tester.element(find.byType(SuggestSlot).last),
      ).read(planLandingsProvider).land(world.chat.messagesIn(id).last.id);
      await tester.pumpAndSettle();
      expect(chip(strings.chatPlanSplit), findsNothing);
      expect(chip(strings.chatPlanBring), findsNothing);
      expect(notNow(), findsNothing);
    });

    testWidgets('another message clears them, and offers its own', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      await send(tester, world, both);

      await send(tester, world, 'See you all there');
      expect(chip(strings.chatPlanSplit), findsNothing);
      expect(chip(strings.chatPlanBring), findsNothing);
      expect(notNow(), findsNothing);

      await send(tester, world, 'I paid \$12 for pie');
      expect(chip(strings.chatPlanSplit), findsOneWidget);
    });
  });

  group('Done when 3: a chip opens the hold menu\'s form', () {
    testWidgets('with the message and what the reader found', (tester) async {
      final world = ChatWorld(sam);
      final starts = FakeSuggestStarts();
      await openCrewWithStarts(tester, world, starts);
      await send(tester, world, 'Leftovers lunch Sunday at 1?');

      await tester.tap(chip(strings.chatSuggestEvent));
      await tester.pumpAndSettle();
      final (action, source, reading) = starts.opened.single;
      expect(action, PlanAction.event);
      expect(
        source.messageId,
        world.chat.messagesIn(world.crewChatKey).last.id,
      );
      expect(source.room, ChatRoom.group(world.groupId));
      expect(source.own, isTrue);
      expect(reading.name, 'Leftovers lunch');
      expect(reading.days, hasLength(1));
      expect(reading.time, isNotNull);
    });

    testWidgets('a second tap while its form is open opens nothing more', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      final open = Completer<bool>();
      final starts = _HeldStarts(open);
      await openWithStarts(tester, world, id, starts);
      await send(tester, world, 'I’ll bring chips');

      await tester.tap(chip(strings.chatPlanBring));
      await tester.tap(chip(strings.chatPlanBring));
      await tester.pump();
      expect(starts.opens, 1);
      open.complete(false);
      await tester.pumpAndSettle();
    });
  });

  group('Done when 4: no chip', () {
    testWidgets('for a new plan in an event’s chat (Caleb, Dec 15)', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      await send(tester, world, 'Leftovers lunch Sunday at 1?');
      expect(chip(strings.chatSuggestEvent), findsNothing);
      expect(notNow(), findsNothing);
      await send(tester, world, 'Game night, Fri or Sat?');
      expect(chip(strings.chatPlanPoll), findsNothing);
      expect(notNow(), findsNothing);
    });

    testWidgets('for a message with no plan in it', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      await send(tester, world, 'Running ten minutes late');
      expect(notNow(), findsNothing);
    });

    testWidgets('while the message is still sending', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      final hold = world.chat.hold = Completer<void>();

      await type(tester, 'I’ll bring chips');
      await tapSend(tester, settle: false);
      await tester.pump(const Duration(seconds: 2));
      expect(notNow(), findsNothing);

      hold.complete();
      await settleChips(tester);
      expect(chip(strings.chatPlanBring), findsOneWidget);
    });

    testWidgets('for the bring list when it is off', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world, bringListOn: false);
      await openWithStarts(tester, world, id, FakeSuggestStarts());
      await send(tester, world, 'I’ll bring chips');
      expect(notNow(), findsNothing);
    });

    testWidgets('for an action whose form isn\'t built yet', (tester) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      final starts = FakeSuggestStarts(ready: {PlanAction.split});
      await openWithStarts(tester, world, id, starts);
      await send(
        tester,
        world,
        'Grabbed ice and drinks, \$40. I’ll bring chips too',
      );
      expect(chip(strings.chatPlanSplit), findsOneWidget);
      expect(chip(strings.chatPlanBring), findsNothing);
    });
  });
}

/// Plan actions whose form stays open until [open] completes.
class _HeldStarts extends FakeSuggestStarts {
  _HeldStarts(this.open);

  final Completer<bool> open;
  int opens = 0;

  @override
  Future<bool> start(
    BuildContext context,
    PlanAction action,
    PlanSource source,
    PlanReading reading,
  ) {
    opens++;
    return open.future;
  }
}
