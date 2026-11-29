// The code entry on the small and the large phone at 1x, 2x and 3.1x
// (decision 28), with the sign-in screens' `space-6` sides: six boxes in
// one row inside the width, every digit whole and unshrunk, and the line
// under them never breaking a word, while typing, checking, wrong and
// right.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/code_entry/code_box.dart';
import 'package:rounds/core/widgets/code_entry/code_boxes_row.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show largestTextScale, phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'code_entry_support.dart';
import 'harness.dart';

/// Six boxes side by side inside the entry, none drawn smaller than its
/// digit, nothing overflowing and no word broken.
void expectCodeHolds(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final entry = tester.getRect(find.byType(AppCodeEntry));
  final boxes = [
    for (var i = 0; i < 6; i++) tester.getRect(find.byType(CodeBox).at(i)),
  ];
  for (var i = 0; i < 6; i++) {
    expect(entry.inflate(0.01).contains(boxes[i].topLeft), isTrue);
    expect(entry.inflate(0.01).contains(boxes[i].bottomRight), isTrue);
    expect(boxes[i].top, boxes[0].top);
    expect(boxes[i].height, closeTo(boxes[0].height, 0.01));
    expect(boxes[i].height, greaterThanOrEqualTo(AppSizes.rowMin));
    if (i > 0) expect(boxes[i].left, greaterThan(boxes[i - 1].right));
  }
  // Each box's digit is drawn at its full size: the box is never narrower
  // than the widest digit.
  for (final fitted
      in find
          .descendant(
            of: find.byType(CodeBox),
            matching: find.byType(FittedBox),
          )
          .evaluate()) {
    final outer = (fitted.renderObject! as RenderBox).size;
    final inner = tester.getSize(
      find
          .descendant(
            of: find.byWidget(fitted.widget),
            matching: find.byType(Stack),
          )
          .first,
    );
    expect(outer.width, closeTo(inner.width, 0.01));
  }
  expectNoBrokenWords(tester);
}

/// The gap between the boxes.
double gapOf(WidgetTester tester) => tester
    .widget<Row>(
      find.descendant(
        of: find.byType(CodeBoxesRow),
        matching: find.byType(Row),
      ),
    )
    .spacing;

Future<void> pumpOn(WidgetTester tester, double width, double scale) =>
    pumpComponent(
      tester,
      Padding(
        // The sign-in screens' sides (MvpCode, `space-6`).
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space6),
        child: CodeHost(key: codeHost),
      ),
      width: width,
      textScale: scale,
      margins: false,
    );

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in phoneTextScales) {
      final tight = width == smallPhone && scale == largestTextScale;

      testWidgets('typing holds at $width wide and ${scale}x text', (
        tester,
      ) async {
        await pumpOn(tester, width, scale);
        expectCodeHolds(tester);
        await expectReachable(tester, find.text(helper));
        await typeCode(tester, '808');
        await tester.pumpAndSettle();
        expect(shownCode(tester), '808   ');
        expectCodeHolds(tester);
        // The gaps close to `space-1` only where `space-2` leaves a box
        // narrower than a digit.
        expect(gapOf(tester), tight ? AppSpacing.space1 : AppSpacing.space2);
      });

      testWidgets('checking holds at $width wide and ${scale}x text', (
        tester,
      ) async {
        await pumpOn(tester, width, scale);
        await typeCode(tester, '808080');
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump(AppDurations.durationFast);
        expect(find.text(checking), findsOneWidget);
        expectCodeHolds(tester);
      });

      testWidgets('a wrong code holds at $width wide and ${scale}x text', (
        tester,
      ) async {
        await pumpOn(tester, width, scale);
        await typeCode(tester, '808080');
        codeHost.currentState!.answer(CodeEntryStatus.wrong);
        await tester.pumpAndSettle();
        expect(find.text(wrong), findsOneWidget);
        expectCodeHolds(tester);
        await expectReachable(tester, find.text(wrong));
      });

      testWidgets('a right code holds at $width wide and ${scale}x text', (
        tester,
      ) async {
        await pumpOn(tester, width, scale);
        await typeCode(tester, '808080');
        codeHost.currentState!.answer(CodeEntryStatus.accepted);
        await tester.pumpAndSettle();
        expect(find.text(accepted), findsOneWidget);
        expectCodeHolds(tester);
      });
    }
  }
}
