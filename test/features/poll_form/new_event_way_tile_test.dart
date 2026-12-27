// One of New event's two ways in the new sheet look (V2LookNew): surface
// with the text boxes' 2px fill edge, a plain text-muted icon beside the
// title with no circle behind it, the words under them at the full width,
// and a screen reader hearing one button, as before.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/poll_form/new_event_way_tile.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';

const _date = 'Set a date';
const _dateNote = 'You pick the day. Friends say if they can make it.';
const _poll = 'Poll the group';
const _pollNote = 'Offer a few days. Friends vote, then you pick.';

void main() {
  setUpAll(loadRoboto);

  Widget ways({VoidCallback? onDate}) => AppTileGrid(
    tiles: [
      NewEventWayTile(
        icon: AppIcons.calendar,
        title: _date,
        detail: _dateNote,
        onTap: onDate ?? () {},
      ),
      NewEventWayTile(
        icon: AppIcons.poll,
        title: _poll,
        detail: _pollNote,
        onTap: () {},
      ),
    ],
  );

  Finder tile(String title) => find.widgetWithText(NewEventWayTile, title);

  testWidgets('it is surface with the 2px fill edge and md corners, at '
      'least row-min tall', (tester) async {
    await pumpComponent(tester, ways());
    final boxes = tester
        .widgetList<DecoratedBox>(
          find.descendant(of: tile(_date), matching: find.byType(DecoratedBox)),
        )
        .toList();
    // One box: the tile. No circle behind the icon.
    expect(boxes, hasLength(1));
    final box = boxes.single.decoration as BoxDecoration;
    expect(box.color, colors.surface);
    final edge = (box.border! as Border).top;
    expect(edge.color, colors.fill);
    expect(edge.width, Hairlines.ring);
    expect(box.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
    expect(
      tester.getSize(tile(_date)).height,
      greaterThanOrEqualTo(AppSizes.rowMin),
    );
  });

  testWidgets('the plain text-muted icon sits beside the title, space-2 '
      'apart, and the words go under them, space-1 down, at the full '
      'width', (tester) async {
    await pumpComponent(tester, ways());
    final box = tester.getRect(tile(_date));
    final icon = find.descendant(
      of: tile(_date),
      matching: find.byType(AppIcon),
    );
    expect(tester.widget<AppIcon>(icon).color, colors.textMuted);
    expect(tester.widget<AppIcon>(icon).size, AppSizes.iconSm);
    final mark = tester.getRect(icon);
    final title = tester.getRect(find.text(_date));
    final note = tester.getRect(find.text(_dateNote));
    expect(mark.left - box.left, closeTo(AppSpacing.space3, 0.5));
    expect(mark.top - box.top, greaterThanOrEqualTo(AppSpacing.space3 - 0.5));
    expect(title.left - mark.right, closeTo(AppSpacing.space2, 0.5));
    expect(mark.center.dy, closeTo(title.center.dy, 0.5));
    expect(note.top - title.bottom, closeTo(AppSpacing.space1, 0.5));
    expect(note.left - box.left, closeTo(AppSpacing.space3, 0.5));
    expect(box.right - note.right, closeTo(AppSpacing.space3, 0.5));
    expect(box.bottom - note.bottom, closeTo(AppSpacing.space3, 0.5));
  });

  testWidgets('the whole tile is the tap target, and a screen reader hears '
      'one button with the title and the words', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pumpComponent(tester, ways(onDate: () => taps++));
    await tester.tap(find.text(_dateNote));
    expect(taps, 1);
    expect(
      tester.getSemantics(tile(_date)),
      isSemantics(label: '$_date\n$_dateNote', isButton: true),
    );
    semantics.dispose();
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('holds $width wide at ${scale}x text: the title wraps '
          'beside the icon and no word breaks', (tester) async {
        await pumpComponent(tester, ways(), width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        for (final title in [_date, _poll]) {
          final mark = tester.getRect(
            find.descendant(of: tile(title), matching: find.byType(AppIcon)),
          );
          final words = tester.getRect(find.text(title));
          expect(words.left, greaterThanOrEqualTo(mark.right));
          await expectReachable(tester, tile(title));
        }
        expectNoBrokenWords(tester);
      });
    }
  }
}
