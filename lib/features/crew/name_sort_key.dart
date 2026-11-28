/// What a first name sorts by on the Crew tab: lower case, with the marks
/// taken off Latin letters, so "Élodie" sorts with the E's and "Zoë" with
/// "Zoe", as the phone's own contacts list sorts them. "Æ", "Œ", "ß" and
/// "Þ" sort as the letters they stand for.
///
/// Letters outside Latin keep their place after the Latin ones, in the
/// order of their code points.
String nameSortKey(String name) {
  final out = StringBuffer();
  for (final rune in name.toLowerCase().runes) {
    if (_isCombiningMark(rune)) continue;
    final letter = String.fromCharCode(rune);
    out.write(_folded[letter] ?? letter);
  }
  return out.toString();
}

/// The combining marks a name can carry when it is typed decomposed, such
/// as "e" followed by an acute accent.
bool _isCombiningMark(int rune) => rune >= 0x0300 && rune <= 0x036F;

/// Each accented lower-case Latin letter (Latin-1 and Latin Extended-A),
/// to the plain letters it sorts as.
final Map<String, String> _folded = {
  for (final MapEntry(key: plain, value: marked) in _marked.entries)
    for (final letter in marked.split('')) letter: plain,
};

const Map<String, String> _marked = {
  'a': 'àáâãäåāăą',
  'ae': 'æ',
  'c': 'çćĉċč',
  'd': 'ďđð',
  'e': 'èéêëēĕėęě',
  'g': 'ĝğġģ',
  'h': 'ĥħ',
  'i': 'ìíîïĩīĭįı',
  'ij': 'ĳ',
  'j': 'ĵ',
  'k': 'ķĸ',
  'l': 'ĺļľŀł',
  'n': 'ñńņňŉŋ',
  'o': 'òóôõöøōŏő',
  'oe': 'œ',
  'r': 'ŕŗř',
  's': 'śŝşšſ',
  'ss': 'ß',
  't': 'ţťŧ',
  'th': 'þ',
  'u': 'ùúûüũūŭůűų',
  'w': 'ŵ',
  'y': 'ýÿŷ',
  'z': 'źżž',
};
