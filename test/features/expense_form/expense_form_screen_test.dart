// Add expense (MvpExpenseNew, MvpExpenseNewEmpty, MvpExpenseEvent; Motion
// 16), through the real router on fake repositories: the empty form, the
// form opened from an event, the Which event? sheet, the split, Add and
// its working and failed states, offline, loading and couldn't load.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/expense_form/expense_event_row.dart';
import 'package:rounds/features/money/money_failure.dart';

import '../../support/fake_money_repository.dart';
import '../../support/app_harness.dart';
import 'expense_form_kit.dart';

void main() {
  setUp(() => freshPhone({'pay_links_asked:${sam.id}': true}));

  group('MvpExpenseNewEmpty: nothing filled in', () {
    testWidgets('Cancel, "Add expense", \$0.00, "Pick an event", the line in '
        'place of the people, and a grey Add with its line', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);

      expect(formScreen, findsOneWidget);
      expect(find.byType(AppTabBar), findsNothing);
      expect(topBarText(strings.topBarCancel), findsOneWidget);
      expect(topBarText(strings.expenseFormNewTitle), findsOneWidget);
      expect(
        find.text(strings.expenseFormYouPaid.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text('\$0.00'), findsOneWidget);
      expect(find.text(strings.expenseFormPickAnEvent), findsOneWidget);
      expect(find.text(strings.expenseFormPickEventFirst), findsOneWidget);
      expect(find.byType(AppTileGrid), findsNothing);
      expect(mainButtonEnabled(tester), isFalse);
      expect(find.text(strings.expenseFormAddHint), findsOneWidget);
    });

    testWidgets('Cancel closes it back to the Money tab, adding nothing', (
      tester,
    ) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await typeAmount(tester, '12');

      await tester.tap(topBarText(strings.topBarCancel));
      await tester.pumpAndSettle();
      expect(formScreen, findsNothing);
      expect(find.byType(AppTabBar), findsOneWidget);
      expect(
        (await world.money.overview(MoneyScope.group(seedGroup))).activity,
        isEmpty,
      );
    });
  });

  group('the amount, on the phone\'s own number keyboard', () {
    testWidgets('reads as typed while the keyboard is up, then with its '
        'cents; it never takes more than two decimals or a second point', (
      tester,
    ) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);

      await tester.showKeyboard(amountField);
      await tester.enterText(amountField, '12.5');
      await tester.pump();
      expect(find.text('\$12.5'), findsOneWidget);
      await tester.enterText(amountField, '12.555');
      await tester.enterText(amountField, '12.5.');
      await tester.pump();
      expect(find.text('\$12.5'), findsOneWidget);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('\$12.50'), findsOneWidget);
    });

    testWidgets('stops at expense_amount_max_cents', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);

      await typeAmount(tester, '10000');
      await tester.enterText(amountField, '100001');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('\$10,000.00'), findsOneWidget);
    });
  });

  group('opened from an event', () {
    testWidgets('the event is filled in, and the members going and the '
        'payer start picked; everyone else is a tile, out', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester, eventId: world.friendsgiving);

      expect(find.text('Friendsgiving'), findsOneWidget);
      expect(find.byType(AppTileGrid), findsOneWidget);
      expect(picked(tester, strings.expenseFormYou), isTrue);
      expect(picked(tester, 'Jordan'), isTrue);
      expect(picked(tester, 'Alex'), isTrue);
      // Riley said no; the rest haven't answered.
      for (final name in ['Riley', 'Casey', 'Morgan', 'Taylor']) {
        expect(picked(tester, name), isFalse, reason: name);
      }
      expect(find.text(strings.expenseFormAddAnAmount), findsOneWidget);
    });

    testWidgets('the share splits evenly as the amount is typed, and again '
        'as people are tapped out and in', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester, eventId: world.friendsgiving);

      await typeAmount(tester, '96');
      expect(find.text(strings.expenseFormEach('\$32.00')), findsOneWidget);
      expect(find.text(strings.expenseFormPeopleCount(3)), findsOneWidget);

      await tapShown(tester, tileOf('Riley'));
      expect(picked(tester, 'Riley'), isTrue);
      expect(find.text(strings.expenseFormEach('\$24.00')), findsOneWidget);
      expect(find.text(strings.expenseFormPeopleCount(4)), findsOneWidget);

      await tapShown(tester, tileOf(strings.expenseFormYou));
      expect(picked(tester, strings.expenseFormYou), isFalse);
      expect(find.text(strings.expenseFormEach('\$32.00')), findsOneWidget);
    });

    testWidgets('with nobody in it says to pick someone; with only the '
        'payer, Add stays grey and says to pick a friend', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester, eventId: world.friendsgiving);
      await typeAmount(tester, '10');
      await typeNote(tester, 'Ice');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(mainButtonEnabled(tester), isTrue);
      expect(find.text(strings.expenseFormAddNote), findsOneWidget);

      await tapShown(tester, tileOf('Jordan'));
      await tapShown(tester, tileOf('Alex'));
      expect(mainButtonEnabled(tester), isFalse);
      expect(find.text(strings.expenseFormSomeoneElseHint), findsOneWidget);

      await tapShown(tester, tileOf(strings.expenseFormYou));
      expect(find.text(strings.expenseFormPickSomeone), findsOneWidget);
    });
  });

  group('MvpExpenseEvent: Which event?', () {
    testWidgets('lists the events with a day, upcoming soonest first then '
        'past newest first, never a cancelled one, each with its line', (
      tester,
    ) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await tapShown(tester, eventRow);

      expect(find.text(strings.expenseFormEventSheetTitle), findsOneWidget);
      expect(find.text(strings.expenseFormEventSheetNote), findsOneWidget);
      final rows = tester
          .widgetList<ExpenseEventRow>(find.byType(ExpenseEventRow))
          .map((row) => (row.choice.title, row.line))
          .toList();
      expect(rows, [
        ('Friendsgiving', 'Today · 3 going'),
        ('Pizza + Mario Kart', 'Next Thursday · 0 going'),
        ('Pizza night', '2 weeks ago · 2 went'),
        ('Bonfire night', 'Last month · 0 went'),
      ]);
      expect(find.text('Called off'), findsNothing);
    });

    testWidgets('picking one fills the row in and picks who went; the '
        'picked one is ticked when it opens again', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await pickEvent(tester, 'Pizza night');

      expect(find.text('Pizza night'), findsOneWidget);
      expect(picked(tester, strings.expenseFormYou), isTrue);
      expect(picked(tester, 'Jordan'), isTrue);
      expect(picked(tester, 'Riley'), isTrue);
      expect(picked(tester, 'Alex'), isFalse);

      await tapShown(tester, eventRow);
      final ticked = tester
          .widgetList<ExpenseEventRow>(find.byType(ExpenseEventRow))
          .where((row) => row.picked)
          .map((row) => row.choice.title);
      expect(ticked, ['Pizza night']);
    });

    testWidgets('with no event a cost can go on it says so', (tester) async {
      final world = ExpenseWorld();
      for (final id in [
        world.friendsgiving,
        world.marioKart,
        world.pizzaNight,
        world.bonfire,
      ]) {
        await world.events.cancelAs(id, sam.id);
      }
      await world.pump(tester);
      await openAdd(tester);
      await tapShown(tester, eventRow);
      expect(find.text(strings.expenseFormEventSheetEmpty), findsOneWidget);
    });

    testWidgets('when the events can\'t be read it says so, and Try again '
        'reads them', (tester) async {
      final world = ExpenseWorld();
      world.events.upcomingError = Exception('offline');
      await world.pump(tester);
      await openAdd(tester);
      await tapShown(tester, eventRow);
      expect(find.text(strings.expenseFormEventSheetFailed), findsOneWidget);

      world.events.upcomingError = null;
      await tapShown(tester, find.text(strings.expenseFormEventSheetRetry));
      expect(find.byType(ExpenseEventRow), findsNWidgets(4));
    });
  });

  group('Add expense', () {
    testWidgets('adds the cost with the phone\'s id, Sam as payer and who is '
        'in, then closes back to the Money tab', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await fillIn(tester, world);

      await tapShown(tester, mainButton);
      expect(formScreen, findsNothing);
      final added = world.money.stored(firstNewExpenseId)!;
      expect(added.payerId, sam.id);
      expect(added.amountCents, 9600);
      expect(added.note, 'Groceries');
      expect(added.eventId, world.friendsgiving);
      expect(
        {for (final share in added.shares) share.personId},
        {sam.id, jordan.id, alex.id},
      );
      expect(added.shares.fold(0, (sum, s) => sum + s.amountCents), 9600);
      expect(
        routerOf(tester).routerDelegate.currentConfiguration.uri.path,
        AppRoutes.money,
      );
    });

    testWidgets('while it adds, the button shows the loader and "Adding '
        'expense", and the form takes no taps', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await fillIn(tester, world);
      world.money.hold = Completer<void>();

      await tester.tap(mainButton);
      await tester.pump();
      final button = tester.widget<AppButton>(mainButton);
      expect(button.loading, isTrue);
      expect(button.loadingLabel, strings.expenseFormAdding);
      await tester.tap(tileOf('Jordan'), warnIfMissed: false);
      await tester.pump();
      expect(picked(tester, 'Jordan'), isTrue);

      world.money.hold!.complete();
      await tester.pumpAndSettle();
      expect(formScreen, findsNothing);
    });

    testWidgets('one that fails says so with Retry, keeps everything, and '
        'Retry sends the same cost again', (tester) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await fillIn(tester, world);
      world.money.failure = MoneyFailureKind.offline;

      await tapShown(tester, mainButton);
      expect(find.text(strings.expenseFormAddFailed), findsOneWidget);
      expect(formScreen, findsOneWidget);
      expect(find.text('\$96.00'), findsOneWidget);

      world.money.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(formScreen, findsNothing);
      expect(world.money.stored(firstNewExpenseId), isNotNull);
      expect(world.ids.handedOut, [firstNewExpenseId]);
    });

    testWidgets('an event cancelled meanwhile says to pick another', (
      tester,
    ) async {
      final world = ExpenseWorld();
      await world.pump(tester);
      await openAdd(tester);
      await fillIn(tester, world);
      world.money.failure = MoneyFailureKind.cancelled;

      await tapShown(tester, mainButton);
      expect(find.text(strings.expenseFormEventClosed), findsOneWidget);
    });
  });

  testWidgets('offline, the offline banner sits over the form', (tester) async {
    final world = ExpenseWorld(online: false);
    await world.pump(tester);
    await openAdd(tester);
    expect(
      find.descendant(of: formScreen, matching: find.byType(OfflineBanner)),
      findsOneWidget,
    );

    world.network.online = true;
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: formScreen, matching: find.byType(OfflineBanner)),
      findsNothing,
    );
  });

  testWidgets('while the group is read it shows the skeleton; if that fails '
      'the error state, and Try again opens the form', (tester) async {
    final world = ExpenseWorld();
    await world.pump(tester);
    world.events.eventError = Exception('offline');
    await openAdd(tester, eventId: world.friendsgiving);

    expect(find.text(strings.expenseFormLoadFailedTitle), findsOneWidget);
    world.events.eventError = null;
    await tester.tap(find.byType(AppButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Friendsgiving'), findsOneWidget);
    expect(find.byType(AppTileGrid), findsOneWidget);
  });
}
