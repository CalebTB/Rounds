// Chat piece 7, Part B: a grey line opens its page over the event chat
// (Motion 52; Done when 7 to 9, and 11 for pages).
import 'dart:async';

import 'package:flutter/rendering.dart' show RenderCustomPaint;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/motion/push_transition.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/screen/bring_screen.dart';
import 'package:rounds/features/bring/screen/opened_glow.dart';
import 'package:rounds/features/bring/widgets/bring_row.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money/money_words.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import '../chat/crew_chat_kit.dart';
import 'plan_hold_kit.dart';

/// Friendsgiving's chat with a line for the last of [things] on the bring
/// list and one for Jordan's $40 of ice and drinks, among enough talk that
/// the thread scrolls.
PlanWorld _lines({int things = 1}) {
  final plans = PlanWorld();
  for (var i = 0; i < 20; i++) {
    plans.say(alex, 'Before $i', 9, i);
  }
  for (var i = 1; i < things; i++) {
    plans.bring.slots.add(plans.bring.slot('bring-$i', 'Thing $i', minute: i));
  }
  plans.bring.slots.add(
    plans.bring.slot('bring-chips', 'Chips', minute: 59, claimedBy: sam.id),
  );
  plans.line(
    plans.say(sam, chips, 10, 0),
    ChatMade.bring,
    'bring-chips',
    sam,
    hour: 10,
    minute: 1,
  );
  plans.cost('cost-ice', jordan, 4000, 'ice and drinks');
  plans.line(
    plans.say(jordan, paid, 10, 2),
    ChatMade.cost,
    'cost-ice',
    jordan,
    hour: 10,
    minute: 3,
  );
  for (var i = 0; i < 20; i++) {
    plans.say(alex, 'After $i', 11, i);
  }
  return plans;
}

final _bringLine = inChat(
  find.text(
    strings.chatMadeBring(strings.chatYou, 'chips'),
    findRichText: true,
  ),
);

final _costLine = inChat(
  find.text(
    strings.chatMadeCost(
      jordan.firstName,
      strings.chatMadeCostWhat(strings.amount(4000), 'ice and drinks'),
      8,
    ),
    findRichText: true,
  ),
);

/// Scrolls the thread up to [line].
Future<void> _reach(WidgetTester tester, Finder line) async {
  for (var i = 0; i < 200 && line.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ChatScreen), const Offset(0, 80));
    await tester.pumpAndSettle();
  }
  expect(line.hitTestable(), findsOneWidget);
}

String _backTitle(WidgetTester tester, Type page) => tester
    .widget<AppTopBar>(
      find.descendant(of: find.byType(page), matching: find.byType(AppTopBar)),
    )
    .title!;

Finder _backOf(Type page) =>
    find.descendant(of: find.byType(page), matching: find.byType(TopBarBack));

/// What draws the glow on the page showing.
RenderObject _glow(WidgetTester tester) => tester.renderObject(
  find
      .descendant(
        of: find.byType(OpenedGlow),
        matching: find.byType(CustomPaint),
      )
      .first,
);

/// The most the ring grew, and how many times it came, over the next two
/// seconds.
Future<({double most, int times, Duration? from})> _watchGlow(
  WidgetTester tester,
) async {
  const frame = Duration(milliseconds: 20);
  var most = 0.0;
  var times = 0;
  Duration? from;
  var lit = false;
  for (var i = 0; i < 150; i++) {
    await tester.pump(frame);
    if (find.byType(OpenedGlow).evaluate().isEmpty) continue;
    final canvas = TestRecordingCanvas();
    final box = _glow(tester) as RenderCustomPaint;
    box.painter!.paint(canvas, box.size);
    final rings = [
      for (final call in canvas.invocations)
        if (call.invocation.memberName == #drawDRRect)
          call.invocation.positionalArguments,
    ];
    if (rings.isNotEmpty) {
      final [outer as RRect, inner as RRect, paint as Paint] = rings.single;
      expect(
        paint.color,
        isSameColorAs(tester.element(find.byType(OpenedGlow)).colors.lavender),
      );
      final wide = inner.left - outer.left;
      if (wide > most) most = wide;
      from ??= frame * i;
      if (!lit) times++;
    }
    lit = rings.isNotEmpty;
  }
  return (most: most, times: times, from: from);
}

void main() {
  group('Done when 7: a bring item', () {
    testWidgets('its list slides in over the chat with no tab bar, back '
        'reading Chat, and the item glows once', (tester) async {
      final plans = _lines();
      await plans.world.open(tester, plans.eventId);
      final chat = routerPath(tester);
      await _reach(tester, _bringLine);
      await tester.tap(_bringLine);
      await tester.pump();
      await tester.pump(AppDurations.durationBase ~/ 4);

      // Halfway in: the page from the right, the chat sinking and dimming.
      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byType(BringScreen)).dx, greaterThan(0));
      expect(tester.getTopLeft(find.byType(ChatScreen)).dx, lessThan(0));
      expect(
        tester
            .widget<Dim>(
              find
                  .ancestor(
                    of: find.byType(ChatScreen),
                    matching: find.byType(Dim),
                  )
                  .first,
            )
            .brightness,
        lessThan(1),
      );

      final glow = await _watchGlow(tester);
      expect(glow.times, 1);
      expect(glow.most, closeTo(ChatReplyAmounts.glowSpread, 0.5));
      expect(
        glow.from! + AppDurations.durationBase ~/ 4,
        greaterThanOrEqualTo(AppDurations.durationBase),
        reason: 'once the push has settled',
      );

      expect(find.byType(AppTabBar).hitTestable(), findsNothing);
      expect(_backTitle(tester, BringScreen), strings.chatTitle);
      expect(routerPath(tester), '$chat/${AppRoutes.bringSegment}');
      final row = find.widgetWithText(BringRow, 'Chips');
      expect(row.hitTestable(), findsOneWidget);
      // Its words in the app's style, not Flutter's underlined fallback.
      expect(
        DefaultTextStyle.of(tester.element(row)).style.decoration,
        isNot(TextDecoration.underline),
      );
    });

    testWidgets('an item off the end of a long list comes into view, with '
        'room for its ring', (tester) async {
      final plans = _lines(things: 30);
      await plans.world.open(tester, plans.eventId);
      await _reach(tester, _bringLine);
      await tester.tap(_bringLine);
      await tester.pumpAndSettle();

      final row = find.widgetWithText(BringRow, 'Chips');
      expect(row.hitTestable(), findsOneWidget);
      final list = tester.getRect(
        find.ancestor(of: row, matching: find.byType(CustomScrollView)).first,
      );
      expect(
        tester.getRect(row).bottom + ChatReplyAmounts.glowSpread,
        lessThanOrEqualTo(list.bottom + 0.01),
      );
    });

    testWidgets('opened anywhere else, nothing glows and back names the '
        'event', (tester) async {
      final plans = _lines();
      await plans.world.pump(tester);
      unawaited(
        GoRouter.of(
          tester.element(find.byType(AppTabBar)),
        ).push(AppRoutes.bringOn(AppRoutes.home, plans.eventId)),
      );
      await tester.pump();
      expect((await _watchGlow(tester)).times, 0);
      expect(_backTitle(tester, BringScreen), 'Friendsgiving');
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
    });
  });

  testWidgets('Done when 8: a cost slides in the same way, back reading '
      'Chat, its summary glowing once', (tester) async {
    final plans = _lines();
    await plans.world.open(tester, plans.eventId);
    await _reach(tester, _costLine);
    await tester.tap(_costLine);
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 4);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byType(ExpenseScreen)).dx, greaterThan(0));

    final glow = await _watchGlow(tester);
    expect(glow.times, 1);
    expect(glow.most, closeTo(ChatReplyAmounts.glowSpread, 0.5));
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    expect(_backTitle(tester, ExpenseScreen), strings.chatTitle);
    // The summary is what it was for and the amount.
    for (final words in ['ice and drinks', r'$40.00']) {
      expect(
        find.descendant(
          of: find.byType(OpenedGlow),
          matching: find.text(words),
        ),
        findsOneWidget,
      );
    }

    await tester.tap(_backOf(ExpenseScreen));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseScreen), findsNothing);
    expect(_costLine.hitTestable(), findsOneWidget);
  });

  group('Done when 9: back to the chat as it was left', () {
    testWidgets('Back, or a swipe from the left edge that follows the '
        'finger, keeps the scroll place and the draft', (tester) async {
      final plans = _lines();
      await plans.world.open(tester, plans.eventId);
      final chat = routerPath(tester);
      await type(tester, 'Half a tho');
      await _reach(tester, _bringLine);
      final place = tester.getTopLeft(_bringLine);

      void asLeft() {
        expect(find.byType(BringScreen), findsNothing);
        expect(routerPath(tester), chat);
        expect(tester.getTopLeft(_bringLine), place);
        expect(inChat(find.text('Half a tho')), findsOneWidget);
        expect(find.byType(AppTabBar).hitTestable(), findsNothing);
      }

      await tester.tap(_bringLine);
      await tester.pumpAndSettle();
      await tester.tap(_backOf(BringScreen));
      await tester.pumpAndSettle();
      asLeft();

      await tester.tap(_bringLine);
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(const Offset(2, 400));
      await finger.moveBy(const Offset(40, 0));
      await finger.moveBy(const Offset(160, 0));
      await tester.pump();
      final followed = tester.getTopLeft(find.byType(BringScreen)).dx;
      expect(followed, greaterThan(100));
      await finger.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(
        tester.getTopLeft(find.byType(BringScreen)).dx,
        closeTo(followed + 100, 1),
      );
      await finger.up();
      await tester.pumpAndSettle();
      asLeft();
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('over a crew chat, Back goes to the event chat, then the '
        'crew chat', (tester) async {
      final plans = _lines();
      final world = plans.world;
      world.sayInCrew(jordan, 'Who’s in?', central(11, 28, 9));
      await world.openCrewChat(tester);
      final crewChat = routerPath(tester);
      final eventChat = AppRoutes.chatOn(crewChat, plans.eventId);
      final router = GoRouter.of(tester.element(find.byType(ChatScreen)));
      unawaited(router.push(eventChat));
      await tester.pumpAndSettle();

      for (final (line, page) in [
        (_bringLine, BringScreen),
        (_costLine, ExpenseScreen),
      ]) {
        await _reach(tester, line);
        await tester.tap(line);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_backTitle(tester, page), strings.chatTitle);
        await tester.tap(_backOf(page));
        await tester.pumpAndSettle();
        expect(routerPath(tester), eventChat);
      }
      router.pop();
      await tester.pumpAndSettle();
      expect(routerPath(tester), crewChat);
      expect(inChat(find.text('Who’s in?')), findsOneWidget);
    });
  });

  testWidgets('Done when 11: under Reduce Motion the pages crossfade in and '
      'out where they are, with no glow, the item in view', (tester) async {
    reduceMotion(tester);
    final plans = _lines(things: 30);
    await plans.world.open(tester, plans.eventId);
    for (final (line, page) in [
      (_bringLine, BringScreen),
      (_costLine, ExpenseScreen),
    ]) {
      await _reach(tester, line);
      await tester.tap(line);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(tester.getTopLeft(find.byType(page)).dx, 0);
      expect(tester.getTopLeft(find.byType(ChatScreen)).dx, 0);
      expect((await _watchGlow(tester)).times, 0);
      if (page == BringScreen) {
        expect(
          find.widgetWithText(BringRow, 'Chips').hitTestable(),
          findsOneWidget,
        );
      }
      await tester.tap(_backOf(page));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsNothing);
    }
  });

  for (final (name, phone, textScale) in [
    ('a small phone', smallestPhone, 1.0),
    ('a small phone at the largest text', smallestPhone, largestTextScale),
    ('a large phone', largestPhone, 1.0),
  ]) {
    testWidgets('Done when 12: both pages hold on $name', (tester) async {
      final plans = _lines(things: 30);
      await plans.world.open(
        tester,
        plans.eventId,
        phone: phone,
        textScale: textScale,
      );
      for (final (line, page) in [
        // Nearest the end first, as the thread is only scrolled up.
        (_costLine, ExpenseScreen),
        (_bringLine, BringScreen),
      ]) {
        await _reach(tester, line);
        await tester.tap(line);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(page), findsOneWidget);
        if (page == BringScreen) {
          expect(
            find.widgetWithText(BringRow, 'Chips').hitTestable(),
            findsOneWidget,
          );
        }
        await tester.tap(_backOf(page));
        await tester.pumpAndSettle();
      }
    });
  }
}
