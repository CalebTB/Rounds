// The event page's Costs card (MvpEvent, MvpEventCancelled; Sprint 10):
// "Costs" over the cost as you stand on it (money-1: "Groceries $96 · you
// owe Jordan $16", or for its payer "· 5 haven't paid"), the payer's
// opening the cost's Expense screen in the tab the page is in (what you
// owe opens the pay sheet: event_cost_lines_test.dart); one line each for
// several costs; nothing with none; heard live; kept on a cancelled event. And Add
// expense in the event's More menu, opening the form with the event
// filled in.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_costs_card.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/expense_form/expense_form_screen.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_repository.dart';

import '../../support/app_harness.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'event_test_kit.dart';

/// Everyone but Taylor: six people in a cost.
final six = [sam, jordan, alex, riley, casey, morgan];

/// Jordan's $96 of groceries for [eventId], split six ways: $16 each.
Expense groceries(
  EventWorld world,
  String eventId, {
  String id = 'groceries',
  String note = 'Groceries',
  int cents = 9600,
  List<String>? people,
  Duration ago = const Duration(hours: 2),
}) => world.money.split(
  id: id,
  eventId: eventId,
  eventTitle: 'Friendsgiving',
  payerId: jordan.id,
  amountCents: cents,
  note: note,
  people: people ?? [for (final person in six) person.id],
  createdAt: noonInCentral.subtract(ago).toUtc(),
);

Finder get costsCard => onEvent(find.byType(EventCostsCard));

Finder inCard(Finder finder) =>
    find.descendant(of: costsCard, matching: finder);

/// The widest word of a one-line [paragraph], which Flutter's own reading
/// would give as the whole line.
double widestWord(RenderParagraph paragraph) {
  final painter = TextPainter(
    text: paragraph.text,
    textDirection: paragraph.textDirection,
    textScaler: paragraph.textScaler,
  )..layout();
  final widest = painter.minIntrinsicWidth;
  painter.dispose();
  return widest;
}

void main() {
  testWidgets('with no costs, the card doesn\'t show', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.costsCardTitle)), findsNothing);
  });

  testWidgets('one cost reads as V2NudgeEvent draws it for its payer, and '
      'opens its Expense screen inside Events, keeping the tab bar', (
    tester,
  ) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    groceries(world, id);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(inCard(find.text(strings.costsCardTitle)), findsOneWidget);
    expect(
      inCard(find.text('Groceries \$96 · 5 haven’t paid')),
      findsOneWidget,
    );
    expect(inCard(find.byType(AppRowChevron)), findsOneWidget);

    await tester.tap(costsCard);
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.expenseOn(AppRoutes.events, 'groceries'),
    );
    expect(
      tester.widget<ExpenseScreen>(find.byType(ExpenseScreen)).expenseId,
      'groceries',
    );
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('opened from Home, the cost opens inside Home', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    groceries(world, id);
    await world.pump(tester);
    await openEvent(tester, id, tab: AppRoutes.home);

    await tester.tap(costsCard);
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.expenseOn(AppRoutes.home, 'groceries'),
    );
    // Its back names the event it goes back to, not the tab.
    expect(
      tester
          .widget<AppTopBar>(
            find.descendant(
              of: find.byType(ExpenseScreen),
              matching: find.byType(AppTopBar),
            ),
          )
          .title,
      'Friendsgiving',
    );
  });

  testWidgets('a cost you aren\'t in reads its amount alone', (tester) async {
    final world = EventWorld(taylor);
    final id = world.friendsgiving();
    groceries(world, id);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(inCard(find.text('Groceries \$96')), findsOneWidget);
  });

  testWidgets('several costs: one line each, newest first, each opening its '
      'own', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    groceries(world, id, ago: const Duration(days: 1));
    groceries(
      world,
      id,
      id: 'wine',
      note: 'Wine',
      cents: 3000,
      people: [jordan.id, alex.id, sam.id],
    );
    await world.pump(tester);
    await openEvent(tester, id);

    final lines = tester
        .widgetList<OneLineText>(inCard(find.byType(OneLineText)))
        .map((line) => line.text)
        .toList();
    expect(lines, [
      'Wine \$30 · 2 haven’t paid',
      'Groceries \$96 · 5 haven’t paid',
    ]);
    expect(inCard(find.text(strings.costsCardTitle)), findsOneWidget);
    expect(inCard(find.byType(AppRowChevron)), findsNWidgets(2));

    final second = inCard(find.text('Groceries \$96 · 5 haven’t paid'));
    await tester.ensureVisible(second);
    await tester.pumpAndSettle();
    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.expenseOn(AppRoutes.events, 'groceries'),
    );
  });

  testWidgets('a cost added on another phone shows without a pull down', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(costsCard, findsOneWidget);
    expect(inCard(find.text(strings.costsCardTitle)), findsNothing);

    groceries(world, id);
    world.money.emitChange();
    await tester.pumpAndSettle();
    expect(
      inCard(find.text('Groceries \$96 · you owe Jordan \$16')),
      findsOneWidget,
    );
  });

  testWidgets('a pull down reads the costs again', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);

    groceries(world, id);
    await pullDown(tester);
    await tester.pumpAndSettle();
    expect(inCard(find.text(strings.costsCardTitle)), findsOneWidget);
  });

  testWidgets('back from the Expense screen, the card reads again', (
    tester,
  ) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    groceries(world, id);
    await world.pump(tester);
    await openEvent(tester, id);
    await tester.tap(costsCard);
    await tester.pumpAndSettle();

    // Changed by its payer while it showed, with no change heard.
    groceries(world, id, cents: 12000);
    GoRouter.of(tester.element(find.byType(ExpenseScreen))).pop();
    await tester.pumpAndSettle();
    expect(
      inCard(find.text('Groceries \$120 · 5 haven’t paid')),
      findsOneWidget,
    );
  });

  testWidgets('a cost that can\'t be read leaves the page as it is', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    groceries(world, id);
    world.money.failure = MoneyFailureKind.offline;
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text('Friendsgiving')), findsWidgets);
    expect(inCard(find.text(strings.costsCardTitle)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('while the costs load, nothing stands in for the card; it '
      'shows once they land', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    groceries(world, id);
    final hold = world.money.hold = Completer<void>();
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.eventWhosComing)), findsOneWidget);
    expect(inCard(find.text(strings.costsCardTitle)), findsNothing);

    hold.complete();
    world.money.hold = null;
    await tester.pumpAndSettle();
    expect(inCard(find.text(strings.costsCardTitle)), findsOneWidget);
  });

  testWidgets('a cancelled event keeps its Costs card (MvpEventCancelled)', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(cancelled: true);
    groceries(world, id);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      inCard(find.text('Groceries \$96 · you owe Jordan \$16')),
      findsOneWidget,
    );
    expect(moreButton, findsNothing);
  });

  for (final (who, person) in [('the host', jordan), ('a member', alex)]) {
    testWidgets('$who\'s More: Add expense opens the form with the event '
        'filled in, over the tab bar', (tester) async {
      final world = EventWorld(person);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.costsMenuAddExpense));
      await tester.pumpAndSettle();

      final form = tester.widget<ExpenseFormScreen>(
        find.byType(ExpenseFormScreen),
      );
      expect(form.eventId, id);
      expect(form.expenseId, isNull);
      expect(routerPath(tester), AppRoutes.newExpensePattern);
      expect(find.byType(AppSheetActions), findsNothing);
    });
  }

  group('sizes', () {
    setUpAll(loadRoboto);

    for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('one cost and several, with long words: nothing is '
            'clipped on the ${phone.name} at ${scale}x text', (tester) async {
          final world = EventWorld(alex);
          final one = world.friendsgiving();
          groceries(
            world,
            one,
            note: 'Firewood, snacks and the long drive up',
            cents: 123456,
          );
          final several = world.friendsgiving(title: 'Pizza night');
          groceries(world, several, id: 'a', note: 'Pizza and drinks');
          groceries(world, several, id: 'b', note: 'Extraordinarily');
          await world.pump(tester, phone: phone, textScale: scale);

          for (final id in [one, several]) {
            await openEvent(tester, id);
            // The card is reached by its heading: its lines are cut with
            // "…" on purpose.
            await expectReachable(
              tester,
              inCard(find.text(strings.costsCardTitle)),
              tappable: false,
            );
            final card = tester.getRect(costsCard);
            final lines = inCard(find.byType(OneLineText));
            for (var i = 0; i < lines.evaluate().length; i++) {
              final line = lines.at(i);
              await tester.ensureVisible(line);
              await tester.pumpAndSettle();
              final box = tester.getRect(line);
              expect(
                box.left >= card.left && box.right <= card.right,
                isTrue,
                reason: 'line $i runs off the card',
              );
              expect(line.hitTestable(), findsOneWidget);
            }
            // A line's room: the screen less the page's `space-4` margins,
            // the card's `space-4` sides, the chevron and its gap. Only a
            // word wider than all of it may be cut inside, as
            // "Extraordinarily" is at the largest text on the smallest
            // phone.
            final room =
                phone.size.width -
                AppSpacing.space4 * 4 -
                AppSizes.iconSm -
                AppSpacing.space3;
            expectNoBrokenWordsWithEllipses(
              tester,
              within: costsCard,
              widerThanBox: {
                for (final paragraph
                    in tester.renderObjectList<RenderParagraph>(
                      find.descendant(
                        of: lines,
                        matching: find.byType(RichText),
                      ),
                    ))
                  if (widestWord(paragraph) > room)
                    paragraph.text.toPlainText(),
              },
            );
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  });
}
