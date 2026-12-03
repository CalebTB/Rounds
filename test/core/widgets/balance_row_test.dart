// BalanceRow (MvpMoney's You owe and Owed to you rows): the face, the
// name and what it is for, the amount in its colour, and an action that is
// the row's only target (a row with a button is not itself tappable), and
// no chevron; it holds at
// the smallest and largest phone and the largest text (Sprint 10).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import 'harness.dart';

Widget row({
  bool owedToYou = false,
  VoidCallback? onAction,
  String amount = r'$18',
}) => AppListGroup(
  children: [
    BalanceRow(
      leading: const AppAvatar(name: 'Jordan', color: AvatarColor.plum),
      title: 'Jordan',
      subtitle: 'Cabin weekend',
      amount: amount,
      owedToYou: owedToYou,
      action: AppButton(
        label: 'Pay',
        size: AppButtonSize.small,
        tone: AppButtonTone.accent,
        onPressed: onAction ?? () {},
      ),
    ),
  ],
);

void main() {
  testWidgets('the amount you owe is text; owed to you is mint-ink', (
    tester,
  ) async {
    await pumpComponent(tester, row());
    expect(inkOf(tester, r'$18'), colors.text);
    await pumpComponent(tester, row(owedToYou: true));
    expect(inkOf(tester, r'$18'), colors.mintInk);
  });

  testWidgets('the row is not tappable itself: its action is the only '
      'target; no chevron', (tester) async {
    var acted = 0;
    await pumpComponent(tester, row(onAction: () => acted++));
    await tester.tap(find.text('Cabin weekend'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(acted, 0);
    expect(
      find.ancestor(
        of: find.text('Cabin weekend'),
        matching: find.byType(Pressable),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Pay').first);
    await tester.pumpAndSettle();
    expect(acted, 1);
    expect(find.byType(AppRowChevron), findsNothing);
  });

  testWidgets('a new amount rolls in (Motion 11 · Amount stepper)', (
    tester,
  ) async {
    await pumpComponent(tester, row());
    await pumpComponent(tester, row(amount: r'$30'));
    await tester.pump(AppDurations.durationFast ~/ 4);
    final rolling = tester.widget<Opacity>(
      find
          .ancestor(of: find.text(r'$30'), matching: find.byType(Opacity))
          .first,
    );
    expect(rolling.opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(find.text(r'$30'), findsOneWidget);
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in [1.0, largestText, 3.1]) {
      testWidgets('holds at $width wide and ${scale}x text', (tester) async {
        await pumpComponent(
          tester,
          row(amount: r'$1,234.56'),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester);
      });
    }
  }
}
