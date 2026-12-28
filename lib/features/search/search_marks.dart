import 'package:flutter/painting.dart';

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// The words of what was typed, lower case, as `search_group` reads them:
/// letters and numbers, split at anything else.
List<String> searchWords(String query) => [
  for (final match in _word.allMatches(query)) match.group(0)!.toLowerCase(),
];

/// How many letters and numbers [query] has: search starts at two
/// (`SearchAmounts.lettersToSearch`).
int searchLetters(String query) {
  var letters = 0;
  for (final word in searchWords(query)) {
    letters += word.runes.length;
  }
  return letters;
}

/// The parts of [text] that matched [query], to mark: each word of [text]
/// that begins with a word of [query], as far as that word reaches
/// ("lak" marks the "Lak" of "Lake"). The server matches the start of
/// words and ignores case, and the phone marks the same way.
List<TextRange> searchMarks(String text, String query) {
  final typed = searchWords(query);
  if (typed.isEmpty) return const [];
  final marks = <TextRange>[];
  for (final match in _word.allMatches(text)) {
    final word = match.group(0)!;
    final lower = word.toLowerCase();
    var reach = 0;
    for (final begins in typed) {
      if (lower.startsWith(begins) && begins.length > reach) {
        reach = begins.length;
      }
    }
    if (reach == 0) continue;
    // A letter whose lower case is longer than itself: mark the whole
    // word rather than cut inside a letter.
    final end = lower.length == word.length ? match.start + reach : match.end;
    marks.add(TextRange(start: match.start, end: end));
  }
  return marks;
}
