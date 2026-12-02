// MvpExpensePayLinks: the first time someone adds a cost with no pay links
// saved, a sheet asks for them, once on a phone. It can be skipped.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/pay_links/pay_links_fields.dart';
import 'package:rounds/features/pay_links/prefs_pay_links_ask_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import 'expense_form_kit.dart';

/// The field labelled [label] in the sheet.
Finder sheetField(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(EditableText),
);

Future<bool> askedOnThisPhone(String personId) async =>
    (await SharedPreferences.getInstance()).getBool(
      PrefsPayLinksAskStore.keyFor(personId),
    ) ??
    false;

Future<void> addAndSeeTheSheet(WidgetTester tester, ExpenseWorld world) async {
  await world.pump(tester);
  await openAdd(tester);
  await fillIn(tester, world);
  await tapShown(tester, mainButton);
}

void main() {
  setUp(freshPhone);

  testWidgets('with no pay links saved, Add first asks "How do friends pay '
      'you back?" with the three fields, Save and add expense, and Not now', (
    tester,
  ) async {
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);

    expect(find.text(strings.payLinksTitle), findsOneWidget);
    expect(find.text(strings.payLinksSheetNote), findsOneWidget);
    expect(find.byType(PayLinksFields), findsOneWidget);
    expect(find.text(strings.payLinksVenmo), findsWidgets);
    expect(find.text(strings.payLinksCashApp), findsWidgets);
    expect(find.text(strings.payLinksZelle), findsWidgets);
    expect(find.text(strings.payLinksSheetSave), findsOneWidget);
    expect(find.text(strings.payLinksSheetNotNow), findsOneWidget);
    expect(world.money.stored(firstNewExpenseId), isNull);
  });

  testWidgets('Not now adds the cost without saving links, and the phone '
      'remembers it asked', (tester) async {
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);

    await tapShown(tester, find.text(strings.payLinksSheetNotNow));
    expect(world.money.savedPayLinks, isEmpty);
    expect(world.money.stored(firstNewExpenseId), isNotNull);
    expect(formScreen, findsNothing);
    expect(await askedOnThisPhone(sam.id), isTrue);
  });

  testWidgets('Save and add expense saves what is typed, the @ and \$ off, '
      'then adds the cost', (tester) async {
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);

    await tester.enterText(sheetField(strings.payLinksVenmo), '@sam-k');
    await tester.enterText(sheetField(strings.payLinksCashApp), r'$samk');
    await tester.pump();
    await tapShown(tester, find.text(strings.payLinksSheetSave));

    expect(world.money.savedPayLinks, [
      const PayLinks(venmo: 'sam-k', cashApp: 'samk'),
    ]);
    expect(world.money.stored(firstNewExpenseId), isNotNull);
    expect(formScreen, findsNothing);
    expect(await askedOnThisPhone(sam.id), isTrue);
  });

  testWidgets('Venmo and Cash App take only letters, digits, - and _', (
    tester,
  ) async {
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);

    final venmo = sheetField(strings.payLinksVenmo);
    await tester.enterText(venmo, '@sam_k-1');
    await tester.enterText(venmo, '@sam k');
    await tester.enterText(venmo, 'sam@k');
    await tester.pump();
    expect(tester.widget<EditableText>(venmo).controller.text, '@sam_k-1');
  });

  testWidgets('closing the sheet adds nothing; the next Add asks again, '
      'with what was typed still there', (tester) async {
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);
    await tester.enterText(sheetField(strings.payLinksVenmo), 'sam');
    await tester.pump();

    await tester.tap(find.bySemanticsLabel(strings.sheetClose));
    await tester.pumpAndSettle();
    expect(world.money.stored(firstNewExpenseId), isNull);
    expect(formScreen, findsOneWidget);
    expect(await askedOnThisPhone(sam.id), isFalse);

    await tapShown(tester, mainButton);
    expect(
      tester
          .widget<EditableText>(sheetField(strings.payLinksVenmo))
          .controller
          .text,
      'sam',
    );
  });

  testWidgets('a save that fails says so with Retry, adds nothing yet, and '
      'Retry saves, then adds', (tester) async {
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);
    await tester.enterText(sheetField(strings.payLinksZelle), 'sam@x.test');
    await tester.pump();
    world.money.failure = MoneyFailureKind.offline;

    await tapShown(tester, find.text(strings.payLinksSheetSave));
    expect(find.text(strings.payLinksSaveFailed), findsOneWidget);
    expect(world.money.stored(firstNewExpenseId), isNull);

    world.money.failure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.text(strings.payLinksTitle), findsNothing);
    expect(world.money.savedPayLinks, [const PayLinks(zelle: 'sam@x.test')]);
    expect(world.money.stored(firstNewExpenseId), isNotNull);
  });

  testWidgets('asked once on this phone, it never asks again', (tester) async {
    freshPhone({PrefsPayLinksAskStore.keyFor(sam.id): true});
    final world = ExpenseWorld();
    await addAndSeeTheSheet(tester, world);

    expect(find.text(strings.payLinksTitle), findsNothing);
    expect(world.money.stored(firstNewExpenseId), isNotNull);
  });

  testWidgets('with pay links saved, it never asks', (tester) async {
    final world = ExpenseWorld();
    world.money.putPayLinks(sam.id, const PayLinks(venmo: 'sam'));
    await addAndSeeTheSheet(tester, world);

    expect(find.text(strings.payLinksTitle), findsNothing);
    expect(world.money.stored(firstNewExpenseId), isNotNull);
    expect(await askedOnThisPhone(sam.id), isFalse);
  });
}
