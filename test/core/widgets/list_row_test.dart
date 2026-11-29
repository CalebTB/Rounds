import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import '../../support/real_font.dart';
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
  // Real letter widths, so "fits beside" means it fits on a phone.
  setUpAll(loadRoboto);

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

  // The trailing part and the words: a member row with the Owner chip.
  Widget member() => const AppListRow(
    title: 'You',
    subtitle: 'Birthday Mar 9',
    leading: AppAvatar(name: 'Sam', color: AvatarColor.plum),
    trailing: AppChip(label: 'Owner', compact: true),
  );

  Finder chip() => find.byType(AppChip);
  Finder title() => find.text('You');

  testWidgets('side by side, the chip at the end and centred, as the '
      'boards draw it', (tester) async {
    await pumpComponent(tester, member(), width: smallPhone);
    final row = tester.getRect(find.byType(AppListRow));
    final chipBox = tester.getRect(chip());
    expect(chipBox.right, moreOrLessEquals(row.right - AppSpacing.space4));
    expect(chipBox.center.dy, moreOrLessEquals(row.center.dy, epsilon: 1));
    expect(chipBox.left, greaterThan(tester.getRect(title()).right));
  });

  testWidgets('at about 3.1x on the smallest phone the chip goes under the '
      'words, so the title is never cut short', (tester) async {
    await pumpComponent(tester, member(), width: smallPhone, textScale: 3.1);
    expect(tester.takeException(), isNull);
    final words = tester.getRect(find.text('Birthday Mar 9'));
    final chipBox = tester.getRect(chip());
    expect(chipBox.top, greaterThanOrEqualTo(words.bottom));
    expect(chipBox.left, moreOrLessEquals(tester.getRect(title()).left));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: title(), matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isFalse);
  });

  testWidgets('at 2x on the smallest phone it still fits beside them', (
    tester,
  ) async {
    await pumpComponent(tester, member(), width: smallPhone, textScale: 2);
    final chipBox = tester.getRect(chip());
    expect(chipBox.left, greaterThan(tester.getRect(title()).right));
  });

  // Sam's own row on Crew: at about 3.1x on an everyday phone the chip
  // takes under half the width, but "Birthday" is wider than the room
  // beside it.
  Widget owner() => const AppListRow(
    title: 'You',
    subtitle: 'Birthday Apr 9',
    leading: AppAvatar(name: 'Sam', color: AvatarColor.plum),
    trailing: AppChip(label: 'Owner', compact: true),
  );

  for (final width in [smallPhone, 390.0, 402.0, largePhone]) {
    for (final scale in [1.0, largestText, 3.1]) {
      testWidgets('no word breaks beside the chip: it goes under the words '
          'once their widest word would not fit beside it, at $width wide '
          'and ${scale}x text', (tester) async {
        await pumpComponent(tester, owner(), width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, within: find.byType(AppListRow));
      });
    }
  }

  testWidgets('its height asked ahead, or laid out dry, is the height it '
      'lays out at, the chip under the words or beside them', (tester) async {
    for (final scale in [1.0, 3.1]) {
      await pumpComponent(tester, owner(), width: 390, textScale: scale);
      final box = tester.renderObject<RenderBox>(find.byType(TextAndEnd));
      final width = box.size.width;
      expect(box.getMaxIntrinsicHeight(width), box.size.height);
      expect(box.getMinIntrinsicHeight(width), box.size.height);
      expect(
        box.getDryLayout(BoxConstraints(maxWidth: width)),
        box.size,
        reason: 'at ${scale}x',
      );
    }
  });

  testWidgets('given a minimum height taller than both, side by side they '
      'are centred in it, as a Row centres them', (tester) async {
    await pumpComponent(
      tester,
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin * 2),
        child: TextAndEnd(
          text: const Text('Birthday Mar 9'),
          end: const AppChip(label: 'Owner', compact: true),
        ),
      ),
    );
    final box = tester.getRect(find.byType(TextAndEnd));
    expect(box.height, AppSizes.rowMin * 2);
    expect(tester.getCenter(find.byType(AppChip)).dy, box.center.dy);
    expect(tester.getCenter(find.text('Birthday Mar 9')).dy, box.center.dy);
  });

  testWidgets('right to left, the chip sits at the left end, or under the '
      'words at their start', (tester) async {
    Future<void> pump(double scale) => pumpComponent(
      tester,
      Directionality(textDirection: TextDirection.rtl, child: member()),
      width: smallPhone,
      textScale: scale,
    );
    await pump(1);
    final row = tester.getRect(find.byType(AppListRow));
    expect(
      tester.getRect(chip()).left,
      moreOrLessEquals(row.left + AppSpacing.space4),
    );
    await pump(3.1);
    expect(
      tester.getRect(chip()).right,
      moreOrLessEquals(tester.getRect(title()).right),
    );
  });
}
