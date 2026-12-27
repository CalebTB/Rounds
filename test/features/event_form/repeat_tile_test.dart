// A Repeats tile is the board's size (V2LookRepeats: `space-3` in all
// round, at least `row-min` tall, the words centred up and down), its tick
// ends the title's own row and keeps its room while hidden, and the title
// keeps clear of it at every text size, without a word breaking.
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
      'space-3 in and centred up and down', (tester) async {
    await pumpComponent(
      tester,
      grid([('Every week', 'On Thursdays'), ('Never', 'Just this once')]),
    );
    final tile = tester.getRect(find.byType(RepeatTile).first);
    final title = tester.getRect(find.text('Every week'));
    final note = tester.getRect(find.text('On Thursdays'));
    // The board's 64: its two lines and `space-3` above and below.
    expect(
      tile.height,
      closeTo(title.height + note.height + AppSpacing.space3 * 2, 0.5),
    );
    expect(tile.height, greaterThanOrEqualTo(AppSizes.rowMin));
    expect(title.top - tile.top, closeTo(tile.bottom - note.bottom, 0.5));
    expect(title.left - tile.left, closeTo(AppSpacing.space3, 0.5));
    expect(note.left - tile.left, closeTo(AppSpacing.space3, 0.5));
  });

  testWidgets('the tick ends the title\'s row, space-1 after it and space-3 '
      'from the edge, and the second line has the full width', (tester) async {
    await pumpComponent(
      tester,
      grid([('Every week', 'On Thursdays'), ('Never', 'Just this once')]),
    );
    final tile = tester.getRect(find.byType(RepeatTile).first);
    final title = tester.getRect(find.text('Every week'));
    final note = tester.getRect(find.text('On Thursdays'));
    final tick = tester.getRect(find.byType(TileTick).first);
    expect(tick.width, closeTo(AppSizes.iconSm, 0.5));
    expect(tile.right - tick.right, closeTo(AppSpacing.space3, 0.5));
    expect(tick.left - title.right, closeTo(AppSpacing.space1, 0.5));
    expect(tick.center.dy, closeTo(title.center.dy, 0.5));
    expect(tile.right - note.right, closeTo(AppSpacing.space3, 0.5));
  });

  testWidgets('the tick keeps its room while hidden, so a pick never moves '
      'the words or changes the tile\'s size', (tester) async {
    var picked = 0;
    await pumpComponent(
      tester,
      StatefulBuilder(
        builder: (context, setState) => AppTileGrid(
          exclusive: true,
          tiles: [
            for (final (i, title) in ['Every week', 'Never'].indexed)
              RepeatTile(
                title: title,
                note: 'Just this once',
                picked: i == picked,
                onTap: () => setState(() => picked = i),
              ),
          ],
        ),
      ),
    );
    final tile = tester.getRect(find.byType(RepeatTile).last);
    final words = tester.getRect(find.text('Never'));
    await tester.tap(find.text('Never'));
    await tester.pumpAndSettle();
    expect(picked, 1);
    expect(tester.getRect(find.byType(RepeatTile).last), tile);
    expect(tester.getRect(find.text('Never')), words);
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
