// Add expense holds on the smallest and the largest phone at the default,
// twice and the largest text: empty, filled in from an event with the
// largest amount and the longest note, with Which event? open and with the
// pay links sheet open. Nothing is cut short, the form scrolls rather than
// clipping, no word is broken, and Add expense can always be reached.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/expense_form/expense_event_row.dart';
import 'package:rounds/features/pay_links/pay_links_fields.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'expense_form_kit.dart';

/// The longest note, `expense_note_max_length`'s 60 characters.
const longNote = 'Groceries, ice, cups, plates and a big pumpkin pie from Lou!';

void main() {
  setUpAll(loadRoboto);

  test('the long note is as long as the limit', () {
    expect(longNote.runes.length, 60);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('empty: every part is reachable $where', (tester) async {
        freshPhone({'pay_links_asked:${sam.id}': true});
        final world = ExpenseWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openAdd(tester);

        expect(tester.takeException(), isNull);
        await expectReachable(tester, amountField, tappable: false);
        await expectReachable(tester, noteField, tappable: false);
        await expectReachable(tester, eventRow);
        await expectReachable(
          tester,
          find.text(strings.expenseFormPickEventFirst),
          tappable: false,
        );
        await showMainButton(tester);
        await expectReachable(tester, mainButton, whole: true);
        expectNoBrokenWords(tester);
      });

      testWidgets('filled in from an event with the largest amount and the '
          'longest note $where', (tester) async {
        freshPhone({'pay_links_asked:${sam.id}': true});
        final world = ExpenseWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openAdd(tester, eventId: world.friendsgiving);
        await typeAmount(tester, '10000');
        await typeNote(tester, longNote);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('\$10,000.00'), findsOneWidget);
        for (final name in [strings.expenseFormYou, 'Jordan', 'Taylor']) {
          await expectReachable(tester, tileOf(name));
        }
        await expectReachable(
          tester,
          find.text(strings.expenseFormEach('\$3,333.33')),
          tappable: false,
        );
        await showMainButton(tester);
        await expectReachable(tester, mainButton, whole: true);
        expectNoBrokenWords(tester);
      });

      testWidgets('Which event? open $where', (tester) async {
        freshPhone({'pay_links_asked:${sam.id}': true});
        final world = ExpenseWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openAdd(tester);
        await tapShown(tester, eventRow);

        expect(tester.takeException(), isNull);
        expect(find.byType(ExpenseEventRow), findsNWidgets(4));
        await expectReachable(tester, find.text('Bonfire night'));
        expectNoBrokenWords(tester);
      });

      testWidgets('the pay links sheet open $where', (tester) async {
        freshPhone();
        final world = ExpenseWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openAdd(tester);
        await fillIn(tester, world);
        await tapMain(tester);

        expect(tester.takeException(), isNull);
        expect(find.byType(PayLinksFields), findsOneWidget);
        await expectReachable(tester, find.text(strings.payLinksSheetSave));
        await expectReachable(tester, find.text(strings.payLinksSheetNotNow));
        expectNoBrokenWords(tester);
      });
    }
  }
}
