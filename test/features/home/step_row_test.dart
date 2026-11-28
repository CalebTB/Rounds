// A step's button sits beside its words while the title fits beside it,
// and goes under the words when it doesn't (MvpHomeNew's step rows, held
// at 320 and 430 points and at the largest text size).
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/step_marker.dart';
import 'package:rounds/features/home/step_row.dart';
import 'package:rounds/features/home/step_row_layout.dart';

import '../../core/widgets/harness.dart';
import '../../support/real_font.dart';

const title = 'Invite friends';
const note = 'Priya, Sam and Jordan are in.';
const label = 'Invite more';

Widget step({
  TextDirection direction = TextDirection.ltr,
  String says = note,
  VoidCallback? onPressed,
}) => Directionality(
  textDirection: direction,
  child: AppListGroup(
    children: [
      StepRow(
        marker: const StepMarker.done(doneLabel: 'Done'),
        title: title,
        note: says,
        action: AppButton(
          label: label,
          size: AppButtonSize.small,
          tone: AppButtonTone.secondary,
          onPressed: onPressed ?? () {},
        ),
      ),
    ],
  ),
);

Rect rectOf(WidgetTester tester, String text) =>
    tester.getRect(find.text(text).first);

Rect buttonRect(WidgetTester tester) => tester.getRect(find.byType(AppButton));

void main() {
  setUpAll(loadRoboto);

  testWidgets('on an everyday phone the button sits at the end, centred on '
      'the words, and the note wraps under the title', (tester) async {
    await pumpComponent(tester, step());
    final words = tester.getRect(find.byType(StepRowLayout));
    final button = buttonRect(tester);
    expect(button.right, words.right);
    expect(button.center.dy, closeTo(words.center.dy, 0.5));
    expect(rectOf(tester, title).right, lessThan(button.left));
    expect(rectOf(tester, note).right, lessThan(button.left));
    expect(rectOf(tester, note).top, rectOf(tester, title).bottom);
  });

  testWidgets('side by side, the row is the words with space-3 above and '
      'below, as the board draws it; the button\'s tap-min target reaches '
      'into that space and takes none of its own', (tester) async {
    // A one-line note, as the board's rows have.
    const short = 'Sam is in.';
    var taps = 0;
    await pumpComponent(tester, step(says: short, onPressed: () => taps++));
    final row = tester.getRect(find.byType(StepRow));
    final words = rectOf(tester, short).bottom - rectOf(tester, title).top;
    expect(row.height, closeTo(words + AppSpacing.space3 * 2, 0.01));

    final target = buttonRect(tester);
    expect(target.height, greaterThanOrEqualTo(AppSizes.tapMin));
    expect(target.height, greaterThan(words));
    expect(target.top, greaterThanOrEqualTo(row.top));
    expect(target.bottom, lessThanOrEqualTo(row.bottom));
    await tester.tapAt(Offset(target.center.dx, target.top + 1));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset(target.center.dx, target.bottom - 1));
    await tester.pumpAndSettle();
    expect(taps, 2);
  });

  for (final (width, scale) in [
    (smallPhone, 1.0),
    (smallPhone, largestText),
    (largePhone, largestText),
  ]) {
    testWidgets('at $width points and ${scale}x text the button goes under '
        'the words and nothing is cut off', (tester) async {
      await pumpComponent(tester, step(), width: width, textScale: scale);
      expect(tester.takeException(), isNull);
      final words = tester.getRect(find.byType(StepRowLayout));
      final button = buttonRect(tester);
      expect(button.left, words.left);
      expect(
        button.top,
        greaterThanOrEqualTo(rectOf(tester, note).bottom + AppSpacing.space2),
      );
      expect(button.bottom, lessThanOrEqualTo(words.bottom));
      for (final text in [title, note, label]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(text).first,
            matching: find.byType(RichText),
            matchRoot: true,
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      }
    });
  }

  testWidgets('right to left, the button sits at the start of the reading '
      'side', (tester) async {
    await pumpComponent(tester, step(direction: TextDirection.rtl));
    final words = tester.getRect(find.byType(StepRowLayout));
    expect(buttonRect(tester).left, words.left);
    expect(rectOf(tester, title).right, words.right);
  });

  testWidgets('its intrinsic height is the height it lays out at', (
    tester,
  ) async {
    for (final scale in [1.0, largestText]) {
      await pumpComponent(tester, step(), textScale: scale);
      final box = tester.renderObject<RenderBox>(find.byType(StepRowLayout));
      expect(box.getMinIntrinsicHeight(box.size.width), box.size.height);
      expect(box.getMaxIntrinsicHeight(box.size.width), box.size.height);
      expect(
        box.getDryLayout(BoxConstraints(maxWidth: box.size.width)),
        box.size,
      );
    }
  });
}
