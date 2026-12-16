import 'plan_span.dart';

/// Finds what someone will bring (Chat piece 4, Builds 2): "I'll bring
/// chips", "I can bring rolls", "bringing pie", and a friend's "Can someone
/// grab ice?". The item is what follows, up to the first comma, "and",
/// "too" or full stop (Decided), without a leading "some", "the", "a" or
/// "an", its first letter a capital. "Grab", "get" and "pick up" count
/// only after someone who'd do it ("I'll grab", "can someone get"), since
/// "let's grab dinner" brings nothing. A pronoun ("I'll bring it") isn't
/// an item.
///
/// Returns the first item, with the span from its verb to its end.
Found<String>? findBring(String text) {
  for (final pattern in [_bring, _fetch]) {
    for (final match in pattern.allMatches(text)) {
      final rest = match[1]!;
      final stop = _stop.firstMatch(rest)?.start ?? rest.length;
      final item = rest
          .substring(0, stop)
          .replaceFirst(_leading, '')
          .replaceAll(_spaces, ' ')
          .trim();
      if (item.isEmpty || _pronouns.contains(item.toLowerCase())) continue;
      return (
        value: '${item[0].toUpperCase()}${item.substring(1)}',
        span: (
          start: match.start,
          end: match.start + match[0]!.length - rest.length + stop,
        ),
      );
    }
  }
  return null;
}

const _who =
    r"(?:i'?ll|i\s+will|i\s+can|i\s+could|i'?m|i\s+am|we'?ll|we\s+can|"
    r"can\s+someone|could\s+someone|can\s+anyone|could\s+anyone|"
    r"can\s+somebody|someone|somebody|anyone|who\s+can|who'?s|who\s+is)";

/// "bring chips", "I'll bring chips", "bringing chips".
final _bring = RegExp(
  '(?:\\b$_who\\s+)?\\b(?:bring|bringing)(?:\\s+(?:over|along))?\\s+(.+)',
  caseSensitive: false,
);

/// "I'll grab ice", "can someone get ice", "who's picking up cups".
final _fetch = RegExp(
  '\\b$_who\\s+(?:grab|grabbing|get|getting|pick\\s+up|picking\\s+up)'
  '\\s+(.+)',
  caseSensitive: false,
);

/// Where an item ends.
final _stop = RegExp(
  r'[,.!?;:\n(]|\s+(?:and|too|also|as\s+well|if|for|at|on|to|with|or|'
  r'tomorrow|tonight|today|this|next|later|then|again)\b',
  caseSensitive: false,
);

final _leading = RegExp(
  r'^(?:(?:some|the|a|an|my|our)\s+)+',
  caseSensitive: false,
);

final _spaces = RegExp(r'\s+');

const _pronouns = {
  'it',
  'them',
  'that',
  'this',
  'those',
  'these',
  'something',
  'anything',
  'stuff',
  'one',
  'some',
  'more',
  'you',
  'me',
};
