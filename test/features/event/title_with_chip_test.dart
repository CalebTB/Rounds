// An event's title with its status chip on the same line (Caleb, Dec 25,
// 2026): the chip right after the title and in the middle of its first
// line, a long title wrapping beside it, and the chip under the title only
// where the title's widest word doesn't fit beside it. The title is drawn
// at its own size either way.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/title_with_chip.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';

const chipWords = 'Picking a day';

Future<void> pumpTitle(
  WidgetTester tester,
  String title, {
  double textScale = 1,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view.physicalSize = smallestPhone.size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: ListView(
              children: [
                TitleWithChip(
                  title: OneWordFits(title, style: AppTextStyles.title1),
                  chip: const AppChip(label: chipWords, compact: true),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The middle of [title]'s first line, down the screen.
double firstLineMiddle(WidgetTester tester, String title, double textScale) =>
    tester.getTopLeft(find.text(title)).dy +
    AppTextStyles.title1.fontSize! *
        AppTextStyles.title1.height! *
        textScale /
        2;

void main() {
  setUpAll(loadRoboto);

  testWidgets('a short title: the chip comes space-3 after it, in the middle '
      'of its line', (tester) async {
    await pumpTitle(tester, 'Game night');
    final title = tester.getRect(find.text('Game night'));
    final chip = tester.getRect(find.byType(AppChip));
    expect(chip.left - title.right, moreOrLessEquals(AppSpacing.space3));
    expect(
      chip.center.dy,
      moreOrLessEquals(firstLineMiddle(tester, 'Game night', 1), epsilon: 1),
    );
  });

  testWidgets('a long title wraps beside the chip, which stays on its first '
      'line', (tester) async {
    const title = 'Board games and a very long walk round the lake';
    await pumpTitle(tester, title);
    final words = tester.getRect(find.text(title));
    final chip = tester.getRect(find.byType(AppChip));
    expect(words.height, greaterThan(chip.height * 2));
    expect(chip.left, greaterThanOrEqualTo(words.right));
    expect(chip.right, lessThanOrEqualTo(smallestPhone.size.width));
    expect(
      chip.center.dy,
      moreOrLessEquals(firstLineMiddle(tester, title, 1), epsilon: 1),
    );
  });

  testWidgets('at the largest text on the smallest phone the chip goes under '
      'the title, which keeps its size', (tester) async {
    const title = 'Board games at the lake';
    await pumpTitle(tester, title, textScale: largestTextScale);
    expect(tester.takeException(), isNull);
    final words = tester.getRect(find.text(title));
    final chip = tester.getRect(find.byType(AppChip));
    expect(chip.top, greaterThanOrEqualTo(words.bottom));
    expect(chip.left, words.left);
    expect(
      tester
          .renderObject<RenderWidestWordFits>(find.byType(WidestWordFits))
          .scale,
      1,
    );
  });

  testWidgets('in a right-to-left language the title starts at the right, '
      'the chip after it', (tester) async {
    await pumpTitle(tester, 'Game night', direction: TextDirection.rtl);
    final title = tester.getRect(find.text('Game night'));
    final chip = tester.getRect(find.byType(AppChip));
    expect(title.right, smallestPhone.size.width);
    expect(title.left - chip.right, moreOrLessEquals(AppSpacing.space3));
  });
}
