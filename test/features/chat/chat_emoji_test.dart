// limits-1 Part B: the phone's copy of the server's one-emoji rule
// (`isOneEmoji`, a copy of `is_emoji`). The phone asks before it sends, so
// the two must say the same: this reads the rule out of the migration and
// fails when the copy is written differently, then runs the database
// test's own lists (supabase/tests/plus_limits_test.sql) through it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_emoji.dart';

const _migration = 'supabase/migrations/20261225233000_plus_limits.sql';

/// The server's pattern, pieced together as `is_emoji` does and written
/// the way Dart writes a character: `\U0001F1E6` as `\u{1F1E6}`.
String _serverPattern() {
  final sql = File(_migration).readAsStringSync();
  final function = sql.substring(
    sql.indexOf('create function public.is_emoji(value text)'),
    sql.indexOf('comment on function public.is_emoji(text)'),
  );
  final one = RegExp(r"select '(.+)' as one").firstMatch(function)!.group(1)!;
  final pieced = function.substring(
    function.indexOf('value ~ (') + 'value ~ ('.length,
    function.indexOf("|| ')\$')") + "|| ')\$'".length,
  );
  final pattern = pieced
      .split('||')
      .map((piece) => piece.trim())
      .map(
        (piece) => piece == 'p.one'
            ? one
            : RegExp(r"^'(.*)'$").firstMatch(piece)!.group(1)!,
      )
      .join();
  return pattern.replaceAllMapped(
    RegExp(r'\\U([0-9A-F]{8})'),
    (match) => '\\u{${match.group(1)!.replaceFirst(RegExp('^0+'), '')}}',
  );
}

void main() {
  test('the phone\'s rule is the server\'s, character for character', () {
    expect(oneEmojiPattern, _serverPattern());
    // And the length the server allows.
    expect(
      File(_migration).readAsStringSync(),
      contains('char_length(value) <= 24'),
    );
  });

  test('one emoji, as a keyboard gives it', () {
    for (final emoji in [
      '🎉',
      '❤️',
      '❤',
      '👍🏽',
      '👨‍👩‍👧‍👦',
      '👩🏽‍❤️‍💋‍👨🏻',
      '🏳️‍🌈',
      '🇺🇸',
      '🏴󠁧󠁢󠁳󠁣󠁴󠁿',
      '1️⃣',
      '🫠',
      '☝🏿',
      '🤷🏾‍♀️',
      '©️',
      '🥧',
    ]) {
      expect(isOneEmoji(emoji), isTrue, reason: emoji);
    }
  });

  test('never a letter, a digit alone, a space or two emoji', () {
    for (final other in [
      '',
      ' ',
      'a',
      '1',
      '#',
      'fire',
      '🎉🎉',
      '🎉 ',
      '🎉a',
      '🇺',
      '🇺🇸🇬🇧',
      '🏽',
      '\u200D',
      '\uFE0F',
      '👨‍',
      '🎉\n',
      '\u202E',
      '${'👨‍' * 12}👨',
    ]) {
      expect(isOneEmoji(other), isFalse, reason: '"$other"');
    }
  });
}
