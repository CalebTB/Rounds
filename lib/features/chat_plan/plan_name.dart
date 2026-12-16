import 'plan_span.dart';

/// Finds what the plan is called (Chat piece 4, Builds 2, and Decided):
///
/// - with an amount, what it was for: "I paid $40 for ice and drinks"
///   gives "Ice and drinks";
/// - otherwise the message's first sentence that isn't about bringing
///   something, with its days, times, amount, "at", "or" and closing
///   punctuation taken off: "Leftovers lunch Sunday at 1?" gives
///   "Leftovers lunch", "Game night, Fri or Sat?" gives "Game night".
///   An opener such as "How about" or "Let's" goes too, and with an amount
///   so does "I paid" or "Grabbed".
///
/// [taken] are the spans of the days, the time and the amount; [bring] the
/// span of a bring clause, whose sentence is skipped. Its first letter is a
/// capital; null when nothing is left.
String? findName(
  String text, {
  required List<PlanSpan> taken,
  PlanSpan? amount,
  PlanSpan? bring,
}) {
  if (amount != null) {
    final after = _forWhat.matchAsPrefix(text, amount.end);
    if (after != null) {
      final name = _clean(
        _without(
          text,
          after.start + after[0]!.length - after[1]!.length,
          after.end,
          taken,
        ),
        paid: true,
      );
      if (name != null) return name;
    }
  }
  for (final sentence in _sentences(text, amount)) {
    if (bring != null && spansOverlap(sentence, bring)) continue;
    final name = _clean(
      _without(text, sentence.start, sentence.end, taken),
      paid: amount != null,
    );
    if (name != null) return name;
  }
  return null;
}

/// "for ice and drinks", up to the end of its clause.
final _forWhat = RegExp(r'\s*(?:for|on)\s+([^,.!?;\n]+)', caseSensitive: false);

/// The message's sentences, split at full stops, "!", "?", ";" and new
/// lines, but not at the point in an amount ("$40.50").
List<PlanSpan> _sentences(String text, PlanSpan? amount) {
  final out = <PlanSpan>[];
  var start = 0;
  for (var i = 0; i < text.length; i++) {
    if (!'.!?;\n'.contains(text[i])) continue;
    if (amount != null && i >= amount.start && i < amount.end) continue;
    if (i > start) out.add((start: start, end: i));
    start = i + 1;
  }
  if (start < text.length) out.add((start: start, end: text.length));
  return out;
}

/// The text from [start] to [end] with every span in [taken] blanked.
String _without(String text, int start, int end, List<PlanSpan> taken) {
  final out = StringBuffer();
  for (var i = start; i < end; i++) {
    out.write(insideAny(i, taken) ? ' ' : text[i]);
  }
  return out.toString();
}

String? _clean(String raw, {required bool paid}) {
  var name = raw.replaceAll(_spaces, ' ').trim();
  String previous;
  do {
    previous = name;
    name = name
        .replaceFirst(_opener, '')
        .replaceFirst(_endsLoose, '')
        .replaceFirst(_startsLoose, '')
        .replaceAll(_spaceBeforeComma, ',')
        .trim();
    if (paid) name = name.replaceFirst(_paid, '').trim();
  } while (name != previous);
  if (!_letter.hasMatch(name)) return null;
  return '${name[0].toUpperCase()}${name.substring(1)}';
}

final _spaces = RegExp(r'\s+');

final _spaceBeforeComma = RegExp(r'\s+,');

final _letter = RegExp('[A-Za-z]');

/// Openers that aren't part of a plan's name.
final _opener = RegExp(
  r"^(?:hey|so|ok|okay|yo|um|also|and)\b[,\s]*|"
  r"^(?:how\s+about|what\s+about|anyone\s+up\s+for|anyone\s+down\s+for|"
  r"who'?s\s+up\s+for|who'?s\s+down\s+for|who\s+wants|up\s+for|down\s+for|"
  r"let'?s\s+do|let'?s\s+have|let'?s|lets|maybe|should\s+we\s+do|"
  r"should\s+we|wanna\s+do|wanna)\s+",
  caseSensitive: false,
);

/// "I paid", "Grabbed" and the like, before what a cost was for.
final _paid = RegExp(
  r'^(?:i\s+)?(?:paid|spent|grabbed|got|bought)(?:\s+for)?\b\s*',
  caseSensitive: false,
);

/// Loose words left at the end once days and times go.
const _endWords =
    r"or|and|at|on|for|this|next|the|from|by|around|with|is|are|either|both";

/// Loose words left at the start.
const _startWords =
    r"(?:for|at|on|from|with)\s+the|or|and|at|on|for|this|next|from|by|"
    r"around|with|either|both|'s";

/// Marks left at either end.
const _marks = r'[,:\-–—&+()]';

final _endsLoose = RegExp(
  '(?:\\s+(?:$_endWords)|\\s*$_marks)+\\s*\$',
  caseSensitive: false,
);
final _startsLoose = RegExp(
  "^\\s*(?:(?:$_startWords)(?=\\s|\$)|$_marks)+\\s*",
  caseSensitive: false,
);
