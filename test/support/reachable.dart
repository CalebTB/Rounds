import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'selector_reachable.dart';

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

/// No word is broken across lines: every paragraph drawn [within] a part,
/// or on the whole screen without one, is at least as wide as its widest
/// word.
///
/// A word breaks only where no layout could keep it whole, so the one
/// exemption a caller may make is [widerThanBox]: paragraphs, by their
/// words, holding a single word wider than all the room they could ever
/// have, each named with a comment at the call, at the sizes where that is
/// so. Each must really break there, so an exemption that has gone stale
/// fails too.
void expectNoBrokenWords(
  WidgetTester tester, {
  Finder? within,
  Set<String> widerThanBox = const {},
}) {
  final paragraphs = within == null
      ? find.byType(RichText)
      : find.descendant(
          of: within,
          matching: find.byType(RichText),
          matchRoot: true,
        );
  final exempted = <String>{};
  for (final element in paragraphs.evaluate()) {
    // Laid out for its size and not drawn: a skeleton's held sample, such
    // as Invite's "WWWWWW" for the widest code, or the face of a button
    // that isn't showing, the working face while it rests and the resting
    // one while it works. Each face is checked where it shows: the working
    // face by the working-state tests (test/core/widgets/
    // button_working_test.dart, Join's sizes test).
    if (_hidden(element)) continue;
    if (inGroupSelector(element)) continue;
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText();
    if (text.trim().isEmpty) continue;
    final breaks =
        paragraph.size.width <
        paragraph.getMinIntrinsicWidth(double.infinity) - _edge;
    if (widerThanBox.contains(text)) {
      expect(
        breaks,
        isTrue,
        reason: '"$text" is exempt as wider than its box, but fits',
      );
      exempted.add(text);
      continue;
    }
    expect(breaks, isFalse, reason: '"$text" breaks inside a word');
  }
  expect(
    exempted,
    widerThanBox,
    reason: 'every exemption is for words that are drawn',
  );
}

/// Whether [element] is laid out under a `Visibility` that hides it.
bool _hidden(Element element) {
  var hidden = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    hidden = widget is Visibility && !widget.visible;
    return !hidden;
  });
  return hidden;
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
