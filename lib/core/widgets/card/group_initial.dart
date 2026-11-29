import 'package:flutter/widgets.dart' show StringCharacters;

/// The words a group name may start with that its letter tile skips
/// (decision 20).
const _leadingArticles = {'the', 'a', 'an'};

/// The letter a group's tile shows: the first letter of its name, upper
/// case, skipping a leading "The", "A" or "An", as the boards draw "The
/// Usuals" with a U (decision 20). A name that is only one of those words
/// keeps its own first letter. An empty name has none.
String groupInitial(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  final first = words.first;
  if (first.isEmpty) return '';
  final skips =
      words.length > 1 && _leadingArticles.contains(first.toLowerCase());
  return (skips ? words[1] : first).characters.first.toUpperCase();
}
