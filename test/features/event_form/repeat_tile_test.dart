// A Repeats tile is the board's size (MvpCreateRepeats: `space-3` by
// `space-4` in, at least `button-lg` and `space-6` tall), and its title
// keeps clear of the tick by keeping room at its end, at every text size,
// without a word breaking.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/repeat_tile.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';

void main() {
  setUpAll(loadRoboto);

  Widget grid(List<(String, String)> tiles, {int picked = 0}) => AppTileGrid(
    exclusive: true,
    tiles: [
      for (final (i, (title, note)) in tiles.indexed)
        RepeatTile(title: title, note: note, picked: i == picked, onTap: () {}),
    ],
  );

  testWidgets('at the default size it is the board\'s height, with the words '
      'space-3 above the bottom', (tester) async {
    await pumpComponent(
      tester,
      grid([('Every week', 'On Thursdays'), ('Never', 'Just this once')]),
    );
    final tile = tester.getRect(find.byType(RepeatTile).first);
    expect(tile.height, closeTo(AppSizes.buttonLg + AppSpacing.space6, 0.5));
    final note = tester.getRect(find.text('On Thursdays'));
    expect(tile.bottom - note.bottom, closeTo(AppSpacing.space3, 0.5));
    expect(
      tester.getRect(find.text('Every week')).left - tile.left,
      closeTo(AppSpacing.space4, 0.5),
    );
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('a long title keeps clear of the tick and no word breaks, '
          '$width wide at ${scale}x text', (tester) async {
        // Many short words, as the real titles are ("Every 2 weeks"), so it
        // runs to the tick at every size.
        const title = 'Every two or three weeks or so';
        await pumpComponent(
          tester,
          grid([(title, 'Set your own'), ('Never', 'Just this once')]),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final words = tester.getRect(find.text(title));
        final tick = tester.getRect(find.byType(TileTick).first);
        expect(words.overlaps(tick), isFalse);
        expect(
          tick.left - words.right,
          greaterThanOrEqualTo(AppSpacing.space1 - 0.5),
        );
        expectNoBrokenWords(tester);
      });
    }
  }
}
