import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reachable.dart';
import 'selector_reachable.dart';

/// `expectNoBrokenWords` for a screen with lines that end in "…" by design
/// (`OneLineText`; Card README, "Names truncate with an ellipsis on one
/// line"), [within] one screen: a tab's root stays built while another
/// tab shows.
///
/// Such a line cuts its words at its end, which the design asks for, so
/// the plain check, which reads a one-line paragraph's whole line as its
/// narrowest, would call every cut line broken. For these the word that
/// must fit is its widest one: each is at least as wide as its widest
/// word, so a word is only cut inside itself when no layout could give it
/// the room, which [widerThanBox] names, as for `expectNoBrokenWords`.
/// Every other paragraph gets `expectNoBrokenWords` itself.
void expectNoBrokenWordsWithEllipses(
  WidgetTester tester, {
  required Finder within,
  Set<String> widerThanBox = const {},
}) {
  final all = find.descendant(of: within, matching: find.byType(RichText));
  final exempted = <String>{};
  var checkedOthers = false;
  for (final element in all.evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (paragraph.maxLines != 1 ||
        paragraph.overflow != TextOverflow.ellipsis ||
        _hidden(element)) {
      checkedOthers = true;
      continue;
    }
    if (inGroupSelector(element)) continue;
    final text = paragraph.text.toPlainText();
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    final widest = painter.minIntrinsicWidth;
    painter.dispose();
    final cut = paragraph.size.width < widest - 0.01;
    if (widerThanBox.contains(text)) {
      expect(cut, isTrue, reason: '"$text" is exempt as wider than its box');
      exempted.add(text);
      continue;
    }
    expect(cut, isFalse, reason: '"$text" is cut inside its widest word');
  }
  if (checkedOthers) {
    expectNoBrokenWords(
      tester,
      within: find.descendant(
        of: within,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              !(widget.maxLines == 1 &&
                  widget.overflow == TextOverflow.ellipsis),
        ),
      ),
      widerThanBox: widerThanBox.difference(exempted),
    );
  }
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
