import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// How far a box may sit past an edge before it counts as cut off: the
/// rounding of a layout, not a visible amount.
const double _edge = 0.01;

/// Checks a friend could see and read all of [finder], scrolling to it
/// when it sits in a scroll view: inside the screen and its scroll area,
/// on top where it can be tapped, and no line of its text cut short.
///
/// Text taller than the space it scrolls in passes when its top and its
/// bottom can each be scrolled into view, since it is read by scrolling.
/// With [whole], as for a button, it must fit on screen all at once.
Future<void> expectReachable(
  WidgetTester tester,
  Finder finder, {
  bool tappable = true,
  bool whole = false,
}) async {
  expect(finder, findsOneWidget);
  final described = finder.describeMatch(Plurality.one);
  final scrollable = find.ancestor(
    of: finder,
    matching: find.byType(Scrollable),
  );
  final scrolls = scrollable.evaluate().isNotEmpty;
  if (scrolls) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  Rect area() {
    final view = tester.view;
    final screen = Offset.zero & view.physicalSize / view.devicePixelRatio;
    return scrolls
        ? tester.getRect(scrollable.first).intersect(screen)
        : screen;
  }

  final box = tester.getRect(finder);
  final shown = area();
  expect(
    box.left >= shown.left - _edge && box.right <= shown.right + _edge,
    isTrue,
    reason: '$described runs off the side: $box in $shown',
  );
  if (scrolls && !whole && box.height > shown.height) {
    await _scrollTo(tester, finder, alignment: 0);
    final top = tester.getRect(finder).top;
    expect(
      top >= shown.top - _edge && top < shown.bottom,
      isTrue,
      reason: '$described: its top line can\'t be scrolled into view',
    );
    await _scrollTo(tester, finder, alignment: 1);
    final bottom = tester.getRect(finder).bottom;
    expect(
      bottom <= shown.bottom + _edge && bottom > shown.top,
      isTrue,
      reason: '$described: its last line can\'t be scrolled into view',
    );
  } else {
    expect(
      box.top >= shown.top - _edge && box.bottom <= shown.bottom + _edge,
      isTrue,
      reason:
          '$described is cut off: it is ${box.height} tall at $box, and '
          'the area it shows in is ${shown.height} tall at $shown',
    );
    if (tappable) {
      expect(
        finder.hitTestable(),
        findsOneWidget,
        reason: '$described is covered by something else',
      );
    }
  }
  final lines = tester.renderObjectList<RenderParagraph>(
    find.descendant(
      of: finder,
      matching: find.byType(RichText),
      matchRoot: true,
    ),
  );
  for (final paragraph in lines) {
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason:
          '$described has text cut short: "${paragraph.text.toPlainText()}"',
    );
  }
}

Future<void> _scrollTo(
  WidgetTester tester,
  Finder finder, {
  required double alignment,
}) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: alignment);
  await tester.pumpAndSettle();
}

/// How opaque [finder] is painted: the product of every opacity above it.
double paintedOpacity(WidgetTester tester, Finder finder) {
  var opacity = 1.0;
  RenderObject? node = tester.renderObject(finder);
  while (node != null) {
    if (node is RenderOpacity) opacity *= node.opacity;
    if (node is RenderAnimatedOpacity) opacity *= node.opacity.value;
    node = node.parent;
  }
  return opacity;
}
