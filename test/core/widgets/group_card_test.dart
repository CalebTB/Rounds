import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import 'harness.dart';

Widget invite() => AppButton(
  label: 'Invite',
  icon: AppIcons.plus,
  size: AppButtonSize.small,
  tone: AppButtonTone.accent,
  onPressed: () {},
);

void main() {
  // Real letter widths, so "fits side by side" means it fits on a phone.
  setUpAll(loadRoboto);

  testWidgets('the hero card: the letter tile, the name and its line', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const GroupCard(name: 'The Usuals', detail: '8 members'),
    );

    final card = tester.widget<AppCard>(find.byType(AppCard));
    expect(card.kind, AppCardKind.hero);
    final tile = find.byType(GroupLetterTile);
    expect(tester.getSize(tile), const Size.square(AppSizes.avatarLg));
    expect(paintedIn(colors.lavender), findsOneWidget);
    final ground = tester.widget<DecoratedBox>(
      find.descendant(of: tile, matching: paintedIn(colors.lavender)),
    );
    expect(
      (ground.decoration as BoxDecoration).borderRadius,
      BorderRadius.circular(AppRadii.radiusLg),
    );
    final letter = tester.widget<Text>(find.text('T'));
    expect(letter.style!.fontSize, AppTextStyles.title1.fontSize);
    final name = tester.widget<Text>(find.text('The Usuals'));
    expect(name.style!.fontSize, AppTextStyles.title2.fontSize);
    expect(inkOf(tester, '8 members'), colors.textMuted);
  });

  testWidgets('the overline is upper case, as Home draws it', (tester) async {
    await pumpComponent(
      tester,
      const GroupCard(
        name: 'The Usuals',
        overline: 'Your group',
        detail: 'Just you so far',
      ),
    );
    expect(find.text('YOUR GROUP'), findsOneWidget);
    final overline = tester.widget<Text>(find.text('YOUR GROUP'));
    expect(overline.style!.fontSize, AppTextStyles.overline.fontSize);
  });

  testWidgets('a custom line sits space-1 under the name', (tester) async {
    await pumpComponent(
      tester,
      const GroupCard(name: 'The Usuals', detailLine: Text('3 friends joined')),
    );
    final name = tester.getRect(find.text('The Usuals'));
    final line = tester.getRect(find.text('3 friends joined'));
    expect(line.top - name.bottom, AppSpacing.space1);
  });

  testWidgets('the action sits on the right when it fits', (tester) async {
    await pumpComponent(
      tester,
      GroupCard(name: 'The Usuals', detail: '8 members', action: invite()),
      platform: TargetPlatform.android,
    );
    final words = tester.getRect(find.text('The Usuals'));
    final button = tester.getRect(find.byType(AppButton));
    expect(button.left, greaterThan(words.right));
    expect(
      button.center.dy,
      closeTo(tester.getCenter(find.byType(GroupLetterTile)).dy, 1),
    );
  });

  testWidgets('the action goes under the words when they would not fit', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      GroupCard(name: 'The Usuals', detail: '8 members', action: invite()),
      width: smallPhone,
      textScale: largestText,
      platform: TargetPlatform.android,
    );
    final words = tester.getRect(find.text('8 members'));
    final button = tester.getRect(find.byType(AppButton));
    expect(button.top, greaterThan(words.top));
    expect(tester.takeException(), isNull);
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('a long name wraps, never cut, at $width wide and the '
        'largest text', (tester) async {
      await pumpComponent(
        tester,
        GroupCard(
          name: 'Thursday night pizza and board games',
          overline: 'Your group',
          detail: '8 members',
          action: invite(),
        ),
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
      final name = tester.widget<Text>(
        find.text('Thursday night pizza and board games'),
      );
      expect(name.maxLines, isNull);
      expect(name.overflow, isNull);
    });
  }
}
