// A wish list link tile (MvpSantaIn, MvpSantaRevealed, MvpSantaInEdit):
// the name over the site, or the site alone with no name; the whole tile
// opens the link; on your own list a remove badge in its corner, with the
// name kept clear of it. Nothing is fetched from the site.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/real_font.dart';
import 'harness.dart';

final grill = Uri.parse('https://www.example.com/shop/grill-set-3-piece');

void main() {
  setUpAll(loadRoboto);

  group('the site a link is on', () {
    test('is its host, without www.', () {
      expect(siteOf(grill), 'example.com');
      expect(
        siteOf(Uri.parse('http://shop.example.org/a?b=c')),
        'shop.example.org',
      );
    });

    test('a link with no host shows as written', () {
      expect(siteOf(Uri.parse('example')), 'example');
    });
  });

  testWidgets('it shows the name over the site, on surface with the edge', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      AppLinkTile(link: grill, name: 'Grill set', onTap: () {}),
    );
    expect(find.text('Grill set'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(
      tester.getRect(find.text('example.com')).top,
      greaterThan(tester.getRect(find.text('Grill set')).bottom),
    );
    expect(paintedIn(colors.surface), findsOneWidget);
    expect(inkOf(tester, 'example.com'), colors.textMuted);
    expect(find.byType(AppIcon), findsOneWidget);
    expect(
      tester.getSize(find.byType(AppLinkTile)).height,
      greaterThanOrEqualTo(AppSizes.dateTileLg),
    );
  });

  testWidgets('with no name, the site takes its place, alone', (tester) async {
    await pumpComponent(
      tester,
      Column(
        children: [
          AppLinkTile(link: grill, onTap: () {}),
          AppLinkTile(link: grill, name: '  ', onTap: () {}),
        ],
      ),
    );
    expect(find.text('example.com'), findsNWidgets(2));
    expect(find.byType(AppIcon), findsNothing);
    expect(
      tester.widget<Text>(find.text('example.com').first).style,
      AppTextStyles.bodyStrong.copyWith(color: colors.text),
    );
  });

  testWidgets('a tap anywhere on it opens it', (tester) async {
    var opened = 0;
    await pumpComponent(
      tester,
      AppLinkTile(link: grill, name: 'Grill set', onTap: () => opened++),
    );
    await tester.tap(find.text('example.com'));
    await tester.tap(find.text('Grill set'));
    expect(opened, 2);
  });

  testWidgets('on your own list its badge removes it, and only that', (
    tester,
  ) async {
    var opened = 0;
    var removed = 0;
    await pumpComponent(
      tester,
      AppLinkTile(
        link: grill,
        name: 'Grill set',
        onTap: () => opened++,
        onRemove: () => removed++,
      ),
    );
    final badge = find.bySemanticsLabel(strings.tileRemoveLink('Grill set'));
    expect(badge, findsOneWidget);
    final target = tester.getRect(badge);
    final tile = tester.getRect(find.byType(AppLinkTile));
    expect(target.width, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(target.height, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(target.topRight, tile.topRight);
    await tester.tap(badge);
    expect((opened, removed), (0, 1));
    // The name keeps clear of the badge.
    final name = tester.getRect(find.text('Grill set'));
    expect(
      name.right,
      lessThanOrEqualTo(tile.right - AppSpacing.space3 - AppSpacing.space6),
    );
  });
}
