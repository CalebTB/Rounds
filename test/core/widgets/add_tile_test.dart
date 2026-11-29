// The Add tile at the end of a tile grid (MvpSantaIn's "Add a link"): one
// target, the plus and the words, `fill` and at least `date-tile-lg` tall,
// whole and unbroken beside a link tile on the small and the large phone
// at every text size.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

void main() {
  setUpAll(loadRoboto);

  testWidgets('a tap anywhere on it adds', (tester) async {
    var taps = 0;
    await pumpComponent(
      tester,
      AppAddTile(label: 'Add a link', onTap: () => taps++),
    );
    await tester.tap(find.byType(AppAddTile));
    expect(taps, 1);
    expect(
      tester.getSize(find.byType(AppAddTile)).height,
      greaterThanOrEqualTo(AppSizes.dateTileLg),
    );
    expect(find.bySemanticsLabel('Add a link'), findsOneWidget);
  });

  testWidgets('it has room at the sides only, none above or below', (
    tester,
  ) async {
    // At the largest text the words wrap under the plus, taller than
    // date-tile-lg: the tile is then just as tall as they are, as the
    // board's `padding: 0 var(--space-3)` lays it out.
    await pumpComponent(
      tester,
      AppAddTile(label: 'Add a link to the list', onTap: () {}),
      width: smallPhone,
      textScale: phoneTextScales.last,
    );
    final tile = tester.getRect(find.byType(AppAddTile));
    final words = tester.getRect(
      find.descendant(of: find.byType(AppAddTile), matching: find.byType(Wrap)),
    );
    expect(words.height, greaterThan(AppSizes.dateTileLg));
    expect(tile.height, moreOrLessEquals(words.height));
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('beside a link tile it holds at $width wide and ${scale}x '
          'text', (tester) async {
        await pumpComponent(
          tester,
          AppTileGrid(
            tiles: [
              AppLinkTile(
                link: Uri.parse('https://example.com/grill'),
                name: 'Grill set',
                onTap: () {},
                onRemove: () {},
              ),
              AppAddTile(label: 'Add a link', onTap: () {}),
            ],
          ),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await expectReachable(tester, find.text('Add a link'), tappable: false);
        expectNoBrokenWords(tester);
      });
    }
  }
}
