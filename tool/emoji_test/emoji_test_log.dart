/// One line of what the emoji test saw (limits-1 Part T).
class EmojiTestLine {
  const EmojiTestLine({
    required this.ms,
    required this.title,
    this.detail = '',
    this.good,
  });

  /// How long after the last ask for the keyboard or the picker, in
  /// milliseconds.
  final int ms;
  final String title;
  final String detail;

  /// True for a pick the server would take, false for one it wouldn't,
  /// null for a note.
  final bool? good;
}

/// Everything the test saw, oldest first, and the same as text to paste
/// back into the thread.
class EmojiTestLog {
  final List<EmojiTestLine> lines = [];

  void add(EmojiTestLine line) => lines.add(line);

  void clear() => lines.clear();

  String report({required Map<String, Object?> phone}) {
    final out = StringBuffer()
      ..writeln('Rounds emoji test (limits-1 Part T)')
      ..writeln('Phone: ${phone['phone'] ?? '?'}, ${phone['system'] ?? '?'}');
    final keyboards = phone['keyboards'];
    if (keyboards is List) {
      out.writeln('Keyboards turned on: ${keyboards.join(', ')}');
    }
    out.writeln('---');
    for (final line in lines) {
      final mark = switch (line.good) {
        true => 'OK  ',
        false => 'NO  ',
        null => '    ',
      };
      out.writeln('$mark+${line.ms} ms  ${line.title}');
      if (line.detail.isNotEmpty) out.writeln('        ${line.detail}');
    }
    return out.toString();
  }
}

/// A text's code points, as "U+1F44D U+1F3FD".
String codePointsOf(String text) => text.runes
    .map((rune) => 'U+${rune.toRadixString(16).toUpperCase().padLeft(4, '0')}')
    .join(' ');
