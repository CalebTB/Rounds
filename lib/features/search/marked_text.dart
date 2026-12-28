import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import 'search_marks.dart';

/// [text] with the parts that matched [query] marked: each on a
/// `lavender` ground with `radius-xs` corners, in `text` (V2SearchResults,
/// `<mark>`). The rest keeps [style].
///
/// A screen reader hears [text] whole, unmarked.
class MarkedText extends StatelessWidget {
  const MarkedText(
    this.text, {
    super.key,
    required this.query,
    required this.style,
    this.maxLines,
  });

  final String text;

  /// What was typed.
  final String query;
  final TextStyle style;

  /// The most lines it shows, ending in an ellipsis, or null for all.
  final int? maxLines;

  /// Where the word that holds a mark ending at [from] ends: its next
  /// space, and no later than [limit].
  int _wordEnd(int from, int limit) {
    var end = from;
    while (end < limit && text[end].trim().isNotEmpty) {
      end++;
    }
    return end;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final marks = searchMarks(text, query);
    final overflow = maxLines == null ? null : TextOverflow.ellipsis;
    if (marks.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }
    // A mark is as tall as its letters, not as the line they sit in.
    final marked = style.copyWith(color: c.text, height: kTextHeightNone);
    // The line draws a widget in it as large as its words are, corners
    // and all, so the corner is given at the size it has before that.
    final size = style.fontSize!;
    final grown = MediaQuery.textScalerOf(context).scale(size) / size;
    final corner = BorderRadius.circular(AppRadii.radiusXs / grown);
    final spans = <InlineSpan>[];
    var at = 0;
    for (final mark in marks) {
      if (mark.start > at) {
        spans.add(TextSpan(text: text.substring(at, mark.start)));
      }
      final box = DecoratedBox(
        decoration: BoxDecoration(color: c.lavender, borderRadius: corner),
        // The line scales a widget in it with its words, so the mark's
        // own words must not grow a second time.
        child: Text(
          text.substring(mark.start, mark.end),
          style: marked,
          textScaler: TextScaler.noScaling,
        ),
      );
      // The rest of the marked word goes in with its mark, so a line
      // never breaks between them: "Lak" then "e", or a full stop left to
      // start a line. A line can break either side of a widget in it.
      final next = marks.indexOf(mark) + 1;
      final wordEnd = _wordEnd(
        mark.end,
        next < marks.length ? marks[next].start : text.length,
      );
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: wordEnd == mark.end
              ? box
              : Text.rich(
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: box,
                      ),
                      TextSpan(text: text.substring(mark.end, wordEnd)),
                    ],
                  ),
                  style: style,
                  textScaler: TextScaler.noScaling,
                ),
        ),
      );
      at = wordEnd;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(children: spans),
          style: style,
          maxLines: maxLines,
          overflow: overflow,
        ),
      ),
    );
  }
}
