// Person tiles and link tiles on the small and the large phone at 1x, 2x
// and 3.1x (decision 28): two per row while every tile's widest word fits
// half the width, a row each once one doesn't, the tiles of a row as tall
// as each other, and never a word broken or a line cut.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/tile/app_tile_grid.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';
import 'tile_support.dart';

final links = AppTileGrid(
  tiles: [
    AppLinkTile(
      link: Uri.parse('https://example.com/a'),
      name: 'Grill set',
      onTap: () {},
      onRemove: () {},
    ),
    AppLinkTile(
      link: Uri.parse('https://example.org/b'),
      name: 'That board game everyone wants',
      onTap: () {},
      onRemove: () {},
    ),
    AppLinkTile(link: Uri.parse('https://www.example.net/c'), onTap: () {}),
  ],
);

/// Every tile sits inside the grid, the two of a row as tall as each
/// other, and the grid says whether it stacked.
void expectGridHolds(WidgetTester tester, Type tile) {
  expect(tester.takeException(), isNull);
  final grid = tester.getRect(find.byType(TileGridLayout));
  final rects = [
    for (final element in find.byType(tile).evaluate())
      tester.getRect(find.byWidget(element.widget)),
  ];
  for (final rect in rects) {
    expect(grid.inflate(0.01).contains(rect.topLeft), isTrue);
    expect(grid.inflate(0.01).contains(rect.bottomRight), isTrue);
  }
  final stacked = tester
      .renderObject<RenderTileGrid>(find.byType(TileGridLayout))
      .stacked;
  if (stacked) {
    for (final rect in rects) {
      expect(rect.width, closeTo(grid.width, 0.01));
    }
  } else {
    expect(rects[1].top, rects[0].top);
    expect(rects[1].height, closeTo(rects[0].height, 0.01));
  }
  expectNoBrokenWords(tester);
}

void main() {
  setUpAll(loadRoboto);

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('person tiles hold at $width wide and ${scale}x text', (
        tester,
      ) async {
        await pumpComponent(
          tester,
          const PeopleHost(start: {'Dana', 'Jordan'}),
          width: width,
          textScale: scale,
        );
        expectGridHolds(tester, AppPersonTile);
        for (final name in tilePeople) {
          await expectReachable(tester, find.text(name));
        }
      });

      testWidgets('link tiles hold at $width wide and ${scale}x text', (
        tester,
      ) async {
        await pumpComponent(tester, links, width: width, textScale: scale);
        expectGridHolds(tester, AppLinkTile);
        await expectReachable(
          tester,
          find.text('That board game everyone wants'),
        );
        await expectReachable(tester, find.text('example.net'));
      });
    }
  }

  testWidgets('at the default size tiles sit two per row on the small phone', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost(), width: smallPhone);
    expect(
      tester.renderObject<RenderTileGrid>(find.byType(TileGridLayout)).stacked,
      isFalse,
    );
  });

  testWidgets('at the largest text on the small phone each has its own row', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const PeopleHost(),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(
      tester.renderObject<RenderTileGrid>(find.byType(TileGridLayout)).stacked,
      isTrue,
    );
  });

  testWidgets('with matchHeights off, a short tile keeps its height at '
      'the top of its row beside a tall one (the Crew tab\'s New circle)', (
    tester,
  ) async {
    Widget grid({required bool match}) => AppTileGrid(
      matchHeights: match,
      tiles: [
        const AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [Text('Climbers'), Text('3 people'), Text('S A P')],
          ),
        ),
        AppAddTile(label: 'New circle', onTap: () {}),
      ],
    );
    await pumpComponent(tester, grid(match: false), width: smallPhone);
    final circle = tester.getRect(find.byType(AppCard));
    final add = tester.getRect(find.byType(AppAddTile));
    expect(add.top, circle.top);
    expect(add.height, lessThan(circle.height));

    await pumpComponent(tester, grid(match: true), width: smallPhone);
    expect(
      tester.getRect(find.byType(AppAddTile)).height,
      tester.getRect(find.byType(AppCard)).height,
    );
  });

  group('three across (the Crew tab\'s Birthdays strip)', () {
    Widget three(List<String> words) => AppTileGrid(
      columns: 3,
      tiles: [
        for (final word in words)
          AppCard(child: Text(word, style: AppTextStyles.footnote)),
      ],
    );

    testWidgets('three short tiles sit side by side, a third each, as tall '
        'as each other', (tester) async {
      await pumpComponent(
        tester,
        three(['Sam', 'Alex', 'Jordan']),
        width: smallPhone,
      );
      final grid = tester.getRect(find.byType(TileGridLayout));
      final rects = [
        for (final element in find.byType(AppCard).evaluate())
          tester.getRect(find.byWidget(element.widget)),
      ];
      expect(
        tester
            .renderObject<RenderTileGrid>(find.byType(TileGridLayout))
            .stacked,
        isFalse,
      );
      for (final rect in rects) {
        expect(rect.top, rects.first.top);
        expect(
          rect.width,
          closeTo((grid.width - AppSpacing.space2 * 2) / 3, 0.01),
        );
      }
      expect(rects[1].left, closeTo(rects[0].right + AppSpacing.space2, 0.01));
    });

    testWidgets('once a word won\'t fit a third, each tile takes a row', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        three(['Sam', 'Alex', 'Jordan']),
        width: smallPhone,
        textScale: 3.1,
      );
      expect(
        tester
            .renderObject<RenderTileGrid>(find.byType(TileGridLayout))
            .stacked,
        isTrue,
      );
      final grid = tester.getRect(find.byType(TileGridLayout));
      for (final element in find.byType(AppCard).evaluate()) {
        expect(
          tester.getRect(find.byWidget(element.widget)).width,
          closeTo(grid.width, 0.01),
        );
      }
      expectNoBrokenWords(tester);
    });
  });
}
