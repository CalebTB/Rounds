// Change an expense: Add expense's form filled in from a cost its payer
// opens from the Expense screen, with Save changes and Delete expense. Only
// the payer can, and only until someone else pays. No board draws it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_failure.dart';

import '../../support/app_harness.dart';
import 'expense_form_kit.dart';

const groceries = 'expense-groceries';

/// Sam's $96 for groceries at Friendsgiving, split with Jordan and Alex.
Expense samsGroceries(ExpenseWorld world) => world.money.split(
  id: groceries,
  eventId: world.friendsgiving,
  eventTitle: 'Friendsgiving',
  payerId: sam.id,
  amountCents: 9600,
  note: 'Groceries',
  people: [sam.id, jordan.id, alex.id],
);

/// [expense] with [personId]'s share paid.
Expense paidBy(Expense expense, String personId) => Expense(
  id: expense.id,
  eventId: expense.eventId,
  eventTitle: expense.eventTitle,
  payerId: expense.payerId,
  amountCents: expense.amountCents,
  note: expense.note,
  createdAt: expense.createdAt,
  shares: [
    for (final share in expense.shares)
      share.personId == personId
          ? ExpenseShare(
              personId: share.personId,
              amountCents: share.amountCents,
              paidAt: testToday.toUtc(),
              markedBy: personId,
            )
          : share,
  ],
);

String locationOf(WidgetTester tester) =>
    routerOf(tester).routerDelegate.currentConfiguration.uri.path;

void main() {
  setUp(freshPhone);

  testWidgets('it opens filled in: the amount, what it was for, the event '
      'and who is in, with Save changes and Delete expense', (tester) async {
    final world = ExpenseWorld();
    samsGroceries(world);
    await world.pump(tester);
    await openChange(tester, groceries);

    expect(topBarText(strings.expenseFormChangeTitle), findsOneWidget);
    expect(find.text('\$96.00'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Friendsgiving'), findsOneWidget);
    expect(picked(tester, strings.expenseFormYou), isTrue);
    expect(picked(tester, 'Jordan'), isTrue);
    expect(picked(tester, 'Alex'), isTrue);
    expect(picked(tester, 'Riley'), isFalse);
    expect(tester.widget<AppButton>(mainButton).label, strings.expenseFormSave);
    expect(find.text(strings.expenseFormSaveNote), findsOneWidget);
    expect(find.text(strings.expenseFormDelete), findsOneWidget);
  });

  testWidgets('Save changes sends the change with the same id and closes '
      'back to the Expense screen; nobody new is asked for pay links', (
    tester,
  ) async {
    final world = ExpenseWorld();
    samsGroceries(world);
    await world.pump(tester);
    await openChange(tester, groceries);

    await tapShown(tester, tileOf('Riley'));
    await typeAmount(tester, '100');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapShown(tester, mainButton);

    expect(formScreen, findsNothing);
    expect(find.text(strings.payLinksTitle), findsNothing);
    final changed = world.money.stored(groceries)!;
    expect(changed.amountCents, 10000);
    expect(changed.splitCount, 4);
    expect(world.ids.handedOut, isEmpty);
    expect(find.byType(ExpenseScreen), findsOneWidget);
  });

  testWidgets('a cost someone has paid closes at once and says so on the '
      'screen under it', (tester) async {
    final world = ExpenseWorld();
    world.money.put(paidBy(samsGroceries(world), jordan.id));
    await world.pump(tester);
    await openChange(tester, groceries);

    expect(formScreen, findsNothing);
    expect(find.text(strings.expenseFormAlreadyPaid), findsOneWidget);
  });

  testWidgets('someone else\'s cost closes at once and says only its payer '
      'can change it', (tester) async {
    final world = ExpenseWorld();
    world.money.split(
      id: groceries,
      eventId: world.friendsgiving,
      eventTitle: 'Friendsgiving',
      payerId: jordan.id,
      amountCents: 9600,
      note: 'Groceries',
      people: [sam.id, jordan.id],
    );
    await world.pump(tester);
    await openChange(tester, groceries);

    expect(formScreen, findsNothing);
    expect(find.text(strings.expenseFormNotYours), findsOneWidget);
  });

  testWidgets('a save refused because someone paid meanwhile closes and '
      'says so', (tester) async {
    final world = ExpenseWorld();
    samsGroceries(world);
    await world.pump(tester);
    await openChange(tester, groceries);
    world.money.failure = MoneyFailureKind.alreadyPaid;

    await tapShown(tester, mainButton);
    expect(formScreen, findsNothing);
    expect(find.text(strings.expenseFormAlreadyPaid), findsOneWidget);
  });

  testWidgets('a save that doesn\'t get through says so with Retry and '
      'keeps the form', (tester) async {
    final world = ExpenseWorld();
    samsGroceries(world);
    await world.pump(tester);
    await openChange(tester, groceries);
    world.money.failure = MoneyFailureKind.offline;

    await tapShown(tester, mainButton);
    expect(formScreen, findsOneWidget);
    expect(find.text(strings.expenseFormSaveFailed), findsOneWidget);
  });

  group('Delete expense', () {
    testWidgets('asks first; Keep it leaves the cost as it is', (tester) async {
      final world = ExpenseWorld();
      samsGroceries(world);
      await world.pump(tester);
      await openChange(tester, groceries);

      await tapShown(tester, find.text(strings.expenseFormDelete));
      expect(find.text(strings.expenseFormDeleteTitle), findsOneWidget);
      expect(find.text(strings.expenseFormDeleteNote), findsOneWidget);
      await tapShown(tester, find.text(strings.expenseFormDeleteKeep));
      expect(world.money.deleted, isEmpty);
      expect(formScreen, findsOneWidget);
    });

    testWidgets('Delete deletes it, and closes the form and its Expense '
        'screen, back to Money, saying so', (tester) async {
      final world = ExpenseWorld();
      samsGroceries(world);
      await world.pump(tester);
      await openChange(tester, groceries);

      await tapShown(tester, find.text(strings.expenseFormDelete));
      await tester.tap(find.text(strings.expenseFormDeleteConfirm));
      // The confirm toast lives a few seconds, so look before it goes.
      for (var i = 0; i < 4; i++) {
        await tester.pump(AppDurations.durationBase);
      }
      expect(find.text(strings.expenseFormDeleted), findsOneWidget);
      await tester.pumpAndSettle();
      expect(world.money.deleted, [groceries]);
      expect(formScreen, findsNothing);
      expect(find.byType(ExpenseScreen), findsNothing);
      expect(locationOf(tester), AppRoutes.money);
    });

    testWidgets('a delete that doesn\'t get through says so with Retry, '
        'which deletes it without asking again', (tester) async {
      final world = ExpenseWorld();
      samsGroceries(world);
      await world.pump(tester);
      await openChange(tester, groceries);
      world.money.failure = MoneyFailureKind.offline;

      await tapShown(tester, find.text(strings.expenseFormDelete));
      await tapShown(tester, find.text(strings.expenseFormDeleteConfirm));
      expect(find.text(strings.expenseFormDeleteFailed), findsOneWidget);
      expect(formScreen, findsOneWidget);

      world.money.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(world.money.deleted, [groceries]);
      expect(formScreen, findsNothing);
    });
  });

  testWidgets('when the cost can\'t be read it shows the error state', (
    tester,
  ) async {
    final world = ExpenseWorld();
    samsGroceries(world);
    await world.pump(tester);
    world.money.failure = MoneyFailureKind.offline;
    await openChange(tester, groceries);

    expect(
      find.descendant(
        of: formScreen,
        matching: find.text(strings.expenseFormLoadFailedTitle),
      ),
      findsOneWidget,
    );
  });
}
