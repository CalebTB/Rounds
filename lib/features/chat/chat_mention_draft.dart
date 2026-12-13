import 'package:flutter/services.dart';

import 'chat_people.dart';

/// The @ being typed in the message box: where it starts and what follows
/// it up to the caret (chat piece 1, Builds 11).
typedef ChatMentionQuery = ({int start, String typed});

/// The mention the caret is in, or null. An @ counts at the start of the
/// box or after a space or a new line, and what follows it up to the caret
/// has no space or new line in it.
ChatMentionQuery? chatMentionQueryOf(TextEditingValue value) {
  final caret = value.selection;
  if (!caret.isValid || !caret.isCollapsed) return null;
  final before = value.text.substring(0, caret.baseOffset);
  final at = before.lastIndexOf(_at);
  if (at < 0) return null;
  if (at > 0 && !_isGap(before[at - 1])) return null;
  final typed = before.substring(at + 1);
  if (typed.split('').any(_isGap)) return null;
  return (start: at, typed: typed);
}

/// The people whose name starts with what is typed after the @, ignoring
/// case: everyone for a bare @, and none when nobody matches.
List<ChatPerson> chatMentionMatches(
  List<ChatPerson> people,
  ChatMentionQuery query,
) {
  final typed = query.typed.toLowerCase();
  return [
    for (final person in people)
      if (person.name.toLowerCase().startsWith(typed)) person,
  ];
}

/// [value] with the mention being typed ([query]) swapped for [person]'s
/// name after its @ and a space, the caret after the space.
TextEditingValue chatMentionPicked(
  TextEditingValue value,
  ChatMentionQuery query,
  ChatPerson person,
) {
  final end = value.selection.baseOffset;
  final name = '$_at${person.name} ';
  final text = value.text.replaceRange(query.start, end, name);
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: query.start + name.length),
  );
}

/// The ids of the [picked] people whose @name is still in [body], in the
/// order they were picked: the mentions a message carries.
List<String> chatMentionIdsIn(String body, List<ChatPerson> picked) => [
  for (final person in picked)
    if (chatMentionRanges(body, [person.name]).isNotEmpty) person.id,
];

/// Where each of [names], after an @, stands whole in [body]: the @ to the
/// name's end, in order, none overlapping. A name followed straight on by
/// a letter or a digit doesn't count.
List<({int start, int end})> chatMentionRanges(
  String body,
  Iterable<String> names,
) {
  final found = <({int start, int end})>[];
  for (final name in names.toSet()) {
    if (name.isEmpty) continue;
    final mention = '$_at$name';
    var from = 0;
    while (true) {
      final start = body.indexOf(mention, from);
      if (start < 0) break;
      final end = start + mention.length;
      from = end;
      if (start > 0 && !_isGap(body[start - 1])) continue;
      if (end < body.length && _wordGoesOn.hasMatch(body[end])) continue;
      found.add((start: start, end: end));
    }
  }
  found.sort((a, b) => a.start.compareTo(b.start));
  final kept = <({int start, int end})>[];
  for (final range in found) {
    if (kept.isEmpty || range.start >= kept.last.end) kept.add(range);
  }
  return kept;
}

const _at = '@';

bool _isGap(String character) => character.trim().isEmpty;

final _wordGoesOn = RegExp(r'[\p{L}\p{N}]', unicode: true);
