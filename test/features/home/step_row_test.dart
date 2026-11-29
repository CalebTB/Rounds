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
import '../../support/reachable.dart';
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

  // At the default text the button is its label and the board's padding,
  // so the title fits beside it on every phone, the smallest included.
  for (final width in [smallPhone, 390.0, largePhone]) {
    testWidgets('at $width points and the default text the button sits at '
        'the end, centred on the words, and the note wraps under the '
        'title', (tester) async {
      await pumpComponent(tester, step(), width: width);
      final words = tester.getRect(find.byType(StepRowLayout));
      final button = buttonRect(tester);
      expect(button.right, words.right);
      expect(button.center.dy, closeTo(words.center.dy, 0.5));
      expect(rectOf(tester, title).right, lessThan(button.left));
      expect(rectOf(tester, note).right, lessThan(button.left));
      expect(rectOf(tester, note).top, rectOf(tester, title).bottom);
      expectNoBrokenWords(tester);
    });
  }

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

  // A note naming friends whose names are as long as the server takes: at
  // about 3.1x on the smallest phone "Maximiliana" is wider than the room
  // beside the circle, though not than the row.
  const longNote =
      'Jordan Maximiliana Josephine Alexandrina, Alex Maximiliana and 3 '
      'more are in.';

  for (final width in [smallPhone, 390.0, largePhone]) {
    for (final scale in [1.0, largestText, 3.1]) {
      testWidgets('no word breaks at $width points and ${scale}x text: the '
          'circle goes over the words once their widest word would not fit '
          'beside it', (tester) async {
        await pumpComponent(
          tester,
          step(says: longNote),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expectNoBrokenWords(tester, within: find.byType(StepRow));
        final circle = tester.getRect(find.byType(StepMarker));
        final words = tester.getRect(find.byType(StepRowLayout));
        if (words.top >= circle.bottom) {
          // Over them, at their start, space-3 below the row's top.
          final row = tester.getRect(find.byType(StepRow));
          expect(circle.left, words.left);
          expect(circle.top - row.top, moreOrLessEquals(AppSpacing.space3));
        } else {
          expect(words.left, circle.right + AppSpacing.space3);
          expect(circle.center.dy, moreOrLessEquals(words.center.dy));
        }
      });
    }
  }

  testWidgets('at about 3.1x on the smallest phone the circle goes over the '
      'words', (tester) async {
    await pumpComponent(
      tester,
      step(says: longNote),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(
      tester.getRect(find.byType(StepRowLayout)).top,
      greaterThanOrEqualTo(tester.getRect(find.byType(StepMarker)).bottom),
    );
  });

  // Two steps, so the second has the hairline above it.
  Widget twoSteps({TextDirection direction = TextDirection.ltr}) =>
      Directionality(
        textDirection: direction,
        child: AppListGroup(
          children: [
            for (final says in [note, longNote])
              StepRow(
                marker: const StepMarker.done(doneLabel: 'Done'),
                title: title,
                note: says,
                action: AppButton(
                  label: label,
                  size: AppButtonSize.small,
                  tone: AppButtonTone.secondary,
                  onPressed: () {},
                ),
              ),
          ],
        ),
      );

  for (final direction in TextDirection.values) {
    for (final (width, scale) in [(390.0, 1.0), (smallPhone, 3.1)]) {
      testWidgets('the hairline above a step starts where its words start, '
          'beside the circle or under it, and runs to the row\'s edge: '
          '$width points, ${scale}x text, ${direction.name}', (tester) async {
        await pumpComponent(
          tester,
          twoSteps(direction: direction),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final second = find.byType(StepRow).last;
        final row = tester.getRect(second);
        final words = tester.getRect(
          find.descendant(of: second, matching: find.byType(StepRowLayout)),
        );
        final circle = tester.getRect(
          find.descendant(of: second, matching: find.byType(StepMarker)),
        );
        expect(find.byType(Divider), findsOneWidget);
        final line = tester.getRect(find.byType(Divider));
        final stacked = words.top >= circle.bottom;
        expect(stacked, scale > 1, reason: 'where the circle goes');
        expect(line.top, row.top);
        if (direction == TextDirection.ltr) {
          expect(line.left, words.left);
          expect(line.right, row.right);
        } else {
          expect(line.right, words.right);
          expect(line.left, row.left);
        }
        if (!stacked) {
          // Beside the circle, where every row's hairline starts after its
          // avatar-sm leading part (`RowHairline`).
          final inset =
              AppSpacing.space4 + AppSizes.avatarSm + AppSpacing.space3;
          expect(
            direction == TextDirection.ltr
                ? line.left - row.left
                : row.right - line.right,
            inset,
          );
        }
      });
    }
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
