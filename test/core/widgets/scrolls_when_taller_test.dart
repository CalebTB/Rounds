// Words that fit their room are shown as they are; words taller than it
// scroll, decided from the words as drawn.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

const words =
    'Couldn’t start Wednesday Night Mario Kart Champions WWW. Check your '
    'connection and try again.';

Future<void> pumpIn(WidgetTester tester, double room) => pumpComponent(
  tester,
  Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: smallPhone,
      height: room,
      child: const Align(
        alignment: Alignment.topLeft,
        child: ScrollsWhenTaller(child: Text(words)),
      ),
    ),
  ),
  inList: false,
);

Finder scroll() =>
    find.ancestor(of: find.text(words), matching: find.byType(Scrollable));

/// How tall the words are at the room's width, as drawn.
double ownHeight(WidgetTester tester) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: find.text(words), matching: find.byType(RichText)),
  );
  return paragraph.getMaxIntrinsicHeight(smallPhone);
}

void main() {
  testWidgets('words that fit are shown as they are, with no scroll view', (
    tester,
  ) async {
    await pumpIn(tester, 800);
    await tester.pump();
    expect(scroll(), findsNothing);
    expect(
      tester.getSize(find.byType(ScrollsWhenTaller)).height,
      ownHeight(tester),
    );
  });

  testWidgets('words taller than the room scroll once the frame that finds '
      'them taller is done, and are cut at the room until then', (
    tester,
  ) async {
    await pumpIn(tester, 800);
    final tall = ownHeight(tester);
    await pumpIn(tester, tall / 2);
    // The frame that measured them: shown from the top, no taller than the
    // room, and no overflow.
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(ScrollsWhenTaller)).height, tall / 2);
    expect(scroll(), findsNothing);

    await tester.pump();
    expect(scroll(), findsOneWidget);
    expect(tester.getSize(find.byType(ScrollsWhenTaller)).height, tall / 2);
    await tester.dragFrom(const Offset(10, 10), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text(words)).bottom,
      moreOrLessEquals(tall / 2),
      reason: 'the last line scrolls into view',
    );
  });

  testWidgets('given room again, the scroll view goes', (tester) async {
    await pumpIn(tester, 800);
    final tall = ownHeight(tester);
    await pumpIn(tester, tall / 2);
    await tester.pump();
    expect(scroll(), findsOneWidget);
    await pumpIn(tester, 800);
    await tester.pump();
    expect(scroll(), findsNothing);
  });

  testWidgets('asked ahead, it answers with the words\' own sizes', (
    tester,
  ) async {
    await pumpIn(tester, 800);
    final box = tester.renderObject<RenderBox>(find.byType(ScrollsWhenTaller));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(words), matching: find.byType(RichText)),
    );
    expect(
      box.getMinIntrinsicWidth(double.infinity),
      paragraph.getMinIntrinsicWidth(double.infinity),
    );
    expect(box.getMaxIntrinsicHeight(smallPhone), ownHeight(tester));
    expect(
      box.getDryLayout(const BoxConstraints(maxWidth: smallPhone)),
      box.size,
    );
  });
}
