import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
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
    // "The" is skipped, as the boards draw it (decision 20).
    expect(find.text('T'), findsNothing);
    final letter = tester.widget<Text>(find.text('U'));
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

  // Crew's card and Home's, as they land for The Usuals.
  final cards = {
    'Crew': () =>
        GroupCard(name: 'The Usuals', detail: '7 members', action: invite()),
    'Home': () => const GroupCard(
      name: 'The Usuals',
      overline: 'Your group',
      detail: 'Just you so far',
    ),
  };

  for (final MapEntry(key: which, value: card) in cards.entries) {
    for (final width in [smallPhone, 390.0, largePhone]) {
      for (final scale in [1.0, largestText, 3.1]) {
        testWidgets('$which: no word breaks at $width wide and ${scale}x '
            'text: the tile goes over the words once their widest word '
            'would not fit beside it', (tester) async {
          await pumpComponent(
            tester,
            card(),
            width: width,
            textScale: scale,
            platform: TargetPlatform.android,
          );
          expect(tester.takeException(), isNull);
          expectNoBrokenWords(tester, within: find.byType(GroupCard));
          final tile = tester.getRect(find.byType(GroupLetterTile));
          final name = tester.getRect(find.text('The Usuals'));
          if (name.top >= tile.bottom) {
            // Over them: at the words' start, space-4 above them.
            expect(tile.left, moreOrLessEquals(name.left));
          } else {
            expect(name.left, tile.right + AppSpacing.space4);
          }
        });
      }
    }
  }

  testWidgets('at the default text the tile sits beside the words, centred '
      'on them, as the boards draw it', (tester) async {
    await pumpComponent(
      tester,
      cards['Home']!(),
      width: smallPhone,
      platform: TargetPlatform.android,
    );
    final tile = tester.getRect(find.byType(GroupLetterTile));
    final words = tester.getRect(
      find.ancestor(of: find.text('The Usuals'), matching: find.byType(Column)),
    );
    expect(words.left, tile.right + AppSpacing.space4);
    expect(words.center.dy, moreOrLessEquals(tile.center.dy));
  });

  testWidgets('at about 3.1x on the smallest phone the tile goes over the '
      'words, at their start, space-4 above them', (tester) async {
    await pumpComponent(
      tester,
      cards['Crew']!(),
      width: smallPhone,
      textScale: 3.1,
      platform: TargetPlatform.android,
    );
    final tile = tester.getRect(find.byType(GroupLetterTile));
    final name = tester.getRect(find.text('The Usuals'));
    expect(name.top - tile.bottom, moreOrLessEquals(AppSpacing.space4));
    expect(tile.left, moreOrLessEquals(name.left));
  });

  testWidgets('right to left, the tile leads from the right: beside the '
      'words, or over them at their start', (tester) async {
    Future<void> pump(double scale) => pumpComponent(
      tester,
      Directionality(textDirection: TextDirection.rtl, child: cards['Crew']!()),
      width: smallPhone,
      textScale: scale,
      platform: TargetPlatform.android,
    );
    await pump(1);
    var tile = tester.getRect(find.byType(GroupLetterTile));
    var name = tester.getRect(find.text('The Usuals'));
    expect(tile.right, moreOrLessEquals(smallPhone - AppSpacing.space4 * 2));
    expect(name.right, moreOrLessEquals(tile.left - AppSpacing.space4));
    await pump(3.1);
    tile = tester.getRect(find.byType(GroupLetterTile));
    name = tester.getRect(find.text('The Usuals'));
    expect(name.top, greaterThanOrEqualTo(tile.bottom));
    expect(tile.right, moreOrLessEquals(name.right));
  });

  testWidgets('its height asked ahead, or laid out dry, is the height it '
      'lays out at, the tile beside the words or over them', (tester) async {
    for (final scale in [1.0, 3.1]) {
      await pumpComponent(
        tester,
        cards['Crew']!(),
        width: smallPhone,
        textScale: scale,
        platform: TargetPlatform.android,
      );
      // The card's own, the outermost: Invite's working face holds one too.
      final box = tester.renderObject<RenderBox>(
        find
            .descendant(
              of: find.byType(GroupCard),
              matching: find.byType(TextAndEnd),
            )
            .first,
      );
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

  testWidgets('with Invite, it goes over the words only once a word or '
      'Invite would not fit beside it, not when the two would not fit side '
      'by side', (tester) async {
    // On an everyday phone at 2x the words and Invite don't fit side by
    // side, so Invite goes under them; each fits beside the tile.
    await pumpComponent(
      tester,
      cards['Crew']!(),
      width: 390,
      textScale: largestText,
      platform: TargetPlatform.android,
    );
    final tile = tester.getRect(find.byType(GroupLetterTile));
    expect(
      tester.getRect(find.byType(AppButton)).left,
      greaterThan(tile.right),
    );
    expect(
      tester.getRect(find.text('The Usuals')).left,
      tile.right + AppSpacing.space4,
    );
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
