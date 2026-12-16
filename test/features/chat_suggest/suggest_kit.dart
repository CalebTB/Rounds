// The chips' tests share this: a chat world whose plan actions are all
// built (pieces 4's forms stand in as a fake), and helpers to send.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat_plan/plan_starter.dart';
import 'package:rounds/features/chat_suggest/suggest_starts.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart' show settleFor;

/// The plan actions as a test wants them: [ready] ones are offered, and
/// [start] records what was opened and answers [made] (true: something
/// was made; false: the person backed out).
class FakeSuggestStarts implements SuggestStarts {
  FakeSuggestStarts({Set<PlanAction>? ready})
    : readyActions = ready ?? PlanAction.values.toSet();

  final Set<PlanAction> readyActions;
  bool made = true;
  final opened = <(PlanAction, PlanSource, PlanReading)>[];

  @override
  bool ready(PlanAction action) => readyActions.contains(action);

  @override
  Future<bool> start(
    BuildContext context,
    PlanAction action,
    PlanSource source,
    PlanReading reading,
  ) async {
    opened.add((action, source, reading));
    return made;
  }
}

/// Friendsgiving (Jordan's, Sat, Nov 28 at 5 PM), with its bring list on
/// unless [bringListOn] is false.
String friendsgivingWithBring(ChatWorld world, {bool bringListOn = true}) =>
    world.events.addEvent(
      id: 'friendsgiving',
      groupId: world.groupId,
      creatorId: jordan.id,
      title: 'Friendsgiving',
      start: StartsAt(central(11, 28, 17)),
      dayZone: zone,
      bringListOn: bringListOn,
    );

/// Opens the app with [starts] in place of piece 4's forms, then
/// [eventId]'s chat.
Future<void> openWithStarts(
  WidgetTester tester,
  ChatWorld world,
  String eventId,
  SuggestStarts starts, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  await _pumpWithStarts(tester, world, starts, phone, textScale);
  await openChat(tester, eventId);
}

/// Opens the app with [starts] in place of piece 4's forms, then the
/// crew chat, where a new plan starts (Caleb, Dec 15).
Future<void> openCrewWithStarts(
  WidgetTester tester,
  ChatWorld world,
  SuggestStarts starts,
) async {
  await _pumpWithStarts(tester, world, starts, everydayPhone, 1);
  final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
  unawaited(router.push(AppRoutes.crewChatOn(AppRoutes.home, world.groupId)));
  // An empty crew chat's faces drift on and never settle.
  await settleFor(tester);
}

Future<void> _pumpWithStarts(
  WidgetTester tester,
  ChatWorld world,
  SuggestStarts starts,
  Phone phone,
  double textScale,
) async {
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    limits: world.limits,
    chat: world.chat,
    headcounts: world.headcounts,
    chatPolls: world.chatPolls,
    chatOutbox: world.outbox,
    chatCopies: world.copies,
    online: world.online,
    clock: world.clock,
    timeZone: zone,
    ids: world.ids,
    phone: phone,
    textScale: textScale,
    overrides: [suggestStartsProvider.overrideWithValue(starts)],
  );
}

/// Types [text] and sends it as a phone does: it shows waiting for a
/// frame while the server takes it, then lands, and the chips rise.
Future<void> send(WidgetTester tester, ChatWorld world, String text) async {
  final hold = world.chat.hold = Completer<void>();
  await type(tester, text);
  await tapSend(tester, settle: false);
  await tester.pump();
  world.chat.hold = null;
  hold.complete();
  await settleChips(tester);
}

/// Lets a sent message settle and its chips rise: the chips wait
/// `durationFast` for it on a timer, which `pumpAndSettle` alone doesn't
/// wait for once nothing else moves (Motion 44).
Future<void> settleChips(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(AppDurations.durationFast);
  await tester.pumpAndSettle();
}

/// The chip reading [label] in the chat.
Finder chip(String label) => inChat(find.text(label));

/// Not now.
Finder notNow() => inChat(find.bySemanticsLabel(strings.chatSuggestNotNow));
