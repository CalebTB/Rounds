// The whole way, with the real screens: from the Rounds+ row in Group
// settings to the Buy screen, the thank-you and back. While the thank-you
// is up, nothing in Group settings changes. Once it is down, On pops in on
// the row (Motion 68), and the Theme and Album rows come with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/manage/manage_plus_row.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass_page/pass_screen.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';

import '../../support/app_harness.dart';
import 'buy/buy_test_kit.dart' show pay;
import 'manage/plus_row_kit.dart';

const _line = 'On you · renews Jan 9, 2028';

/// [finder] in Group settings, also while the Buy screen covers it.
Finder _under(Finder finder) => find.descendant(
  of: find.byType(ManagePlusRow, skipOffstage: false),
  matching: finder,
  skipOffstage: false,
);

final _chip = find.byType(AppChip, skipOffstage: false);

/// Group settings' own rows that only a Rounds+ group has.
final _theme = find.text(strings.groupThemeTitle, skipOffstage: false);

void main() {
  testWidgets('buying from the row: Group settings waits for the thank-you '
      'to go, then On pops in and Theme comes', (tester) async {
    final phone = PlusPhone();
    await phone.openManage(tester);
    expect(_theme, findsNothing);

    await tapAndSettle(tester, plusRow());
    expect(find.byType(BuyScreen), findsOneWidget);
    await pay(tester);
    phone.has(passOf(sam, me: sam));
    phone.store.say(PlusStoreEvent.turnedOn);
    await tester.pumpAndSettle();
    expect(find.text(strings.plusBuyDone), findsOneWidget);
    expect(_under(_chip), findsNothing);

    await tester.ensureVisible(find.text(strings.plusBuyDone));
    await tester.tap(find.text(strings.plusBuyDone));
    // The screen on its way down.
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(_under(_chip), findsNothing);

    var popped = false;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (_under(_chip).evaluate().isEmpty) continue;
      final landing = tester.widget<AppChip>(_under(_chip)).landing?.value;
      if (landing != null && landing > 0 && landing < 1) popped = true;
    }
    expect(popped, isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(BuyScreen), findsNothing);
    expect(find.text(_line), findsOneWidget);
    expect(_theme, findsOneWidget);

    // And the row now opens the pass page.
    await tapAndSettle(tester, plusRow());
    expect(find.byType(PassScreen), findsOneWidget);
  });

  testWidgets('closing without buying leaves the plain row', (tester) async {
    final phone = PlusPhone();
    await phone.openManage(tester);
    await tapAndSettle(tester, plusRow());
    await tester.tap(find.bySemanticsLabel(strings.sheetClose).first);
    await tester.pumpAndSettle();
    expect(find.byType(BuyScreen), findsNothing);
    expect(wordsIn(tester, find.byType(ManagePlusRow)), ['Rounds+']);
    expect(_theme, findsNothing);
  });

  testWidgets('renewing after it ended comes back to On, not the yellow '
      'line', (tester) async {
    final phone = PlusPhone()
      ..has(passOf(sam, me: sam, state: PassState.lapsed, until: since));
    await phone.openManage(tester);
    await tapAndSettle(tester, find.text(strings.plusPassRenew));
    await pay(tester);
    phone.has(passOf(sam, me: sam));
    phone.store.say(PlusStoreEvent.turnedOn);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text(strings.plusBuyDone));
    expect(find.text(strings.plusPassEndedKept), findsNothing);
    expect(find.text(_line), findsOneWidget);
  });
}
