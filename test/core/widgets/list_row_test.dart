import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

Widget group({VoidCallback? onInvite}) => AppListGroup(
  label: 'Balances',
  children: [
    AppListRow(
      title: 'You owe Jordan for the cabin weekend groceries',
      subtitle: 'Cabin weekend · groceries, gas and the boat rental',
      leading: const AppAvatar(name: 'Jordan', color: AvatarColor.plum),
      trailing: AppButton(
        label: 'Pay',
        size: AppButtonSize.small,
        tone: AppButtonTone.accent,
        onPressed: () {},
      ),
    ),
    AppListRow(
      title: 'Calendar feed',
      kind: AppListRowKind.setting,
      trailing: const AppRowValue('On'),
      onTap: onInvite ?? () {},
    ),
    AppListRow(
      title: 'Birthday reminders',
      kind: AppListRowKind.setting,
      trailing: AppSwitch(
        value: true,
        onChanged: (_) {},
        semanticLabel: 'Birthday reminders',
      ),
    ),
    const AppListRow(
      title: 'Leave group',
      kind: AppListRowKind.setting,
      destructive: true,
    ),
  ],
);

void main() {
  testWidgets('a group is surface with the outline edge and its label', (
    tester,
  ) async {
    await pumpComponent(tester, group());
    expect(find.text('BALANCES'), findsOneWidget);
    expect(inkOf(tester, 'BALANCES'), colors.textMuted);
    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(AppListGroup),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, colors.surface);
    expect((decoration.border! as Border).top.color, colors.outline);
  });

  testWidgets('hairlines sit between rows, not above the first', (
    tester,
  ) async {
    await pumpComponent(tester, group());
    final lines = tester.widgetList<Divider>(find.byType(Divider));
    expect(lines.length, 3);
    expect(lines.every((line) => line.color == colors.border), isTrue);
  });

  testWidgets('a row that goes somewhere shows a chevron and is tappable', (
    tester,
  ) async {
    var taps = 0;
    await pumpComponent(tester, group(onInvite: () => taps++));
    expect(find.byType(AppRowChevron), findsOneWidget);
    await tester.tap(find.text('Calendar feed'));
    expect(taps, 1);
  });

  testWidgets('a destructive row is danger, with no chevron', (tester) async {
    await pumpComponent(tester, group());
    expect(inkOf(tester, 'Leave group'), colors.danger);
  });

  testWidgets('rows are at least row-min tall', (tester) async {
    await pumpComponent(tester, group());
    for (final row in tester.widgetList(find.byType(AppListRow))) {
      expect(
        tester.getSize(find.byWidget(row)).height,
        greaterThanOrEqualTo(AppSizes.rowMin),
      );
    }
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        group(),
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
