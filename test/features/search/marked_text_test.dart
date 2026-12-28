// A mark never parts from the rest of its word when a line breaks, and a
// screen reader hears the words whole.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/search/marked_text.dart';

/// "Pine Lakeside" with "Lak" marked, in a box [width] wide.
Future<void> pumpMarked(WidgetTester tester, double width) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        child: MarkedText(
          'Pine Lakeside.',
          query: 'lak',
          style: AppTextStyles.body,
        ),
      ),
    ),
  ),
);

/// The marked word's own piece of the line: its mark and the rest of it.
RenderParagraph word(WidgetTester tester) => tester.renderObject(
  find.descendant(
    of: find.byType(MarkedText),
    matching: find.byWidgetPredicate(
      (w) =>
          w is RichText &&
          w.text.toPlainText().contains('eside') &&
          !w.text.toPlainText().contains('Pine'),
    ),
  ),
);

void main() {
  testWidgets('a line never breaks between a mark and the rest of its word', (
    tester,
  ) async {
    // Wide enough for one line, to learn how wide and tall the word is.
    await pumpMarked(tester, 400);
    final whole = word(tester).size;

    // From the word just fitting to the whole line nearly fitting, the
    // word goes down a line whole: it is never taller than one line.
    for (var width = whole.width + 1; width < 200; width += 3) {
      await pumpMarked(tester, width);
      expect(
        word(tester).size.height,
        whole.height,
        reason: 'at $width wide the mark and its word are on two lines',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a word wider than the line breaks rather than be cut', (
    tester,
  ) async {
    await pumpMarked(tester, 400);
    final whole = word(tester).size;

    await pumpMarked(tester, whole.width / 2);

    expect(tester.takeException(), isNull);
    expect(word(tester).size.height, greaterThan(whole.height));
  });

  testWidgets('a screen reader hears the words whole', (tester) async {
    await pumpMarked(tester, 400);
    expect(find.bySemanticsLabel('Pine Lakeside.'), findsOneWidget);
  });
}
