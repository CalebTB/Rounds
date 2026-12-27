import 'package:flutter_test/flutter_test.dart';

import 'one_emoji.dart';

/// The same cases `supabase/tests/plus_limits_test.sql` asks of `is_emoji`,
/// so the copy on the phone and the server agree.
void main() {
  test('one emoji, as a keyboard sends it', () {
    for (final yes in [
      '🎉',
      '❤️',
      '❤',
      '👍🏽',
      '👨‍👩‍👧‍👦',
      '👩🏽‍❤️‍💋‍👨🏻',
      '🏳️‍🌈',
      '🇺🇸', //
      '🏴󠁧󠁢󠁳󠁣󠁴󠁿', '1️⃣', '🫠', '☝🏿', '🤷🏾‍♀️', '©️',
    ]) {
      expect(isOneEmoji(yes), isTrue, reason: yes);
    }
  });

  test('never a letter, a digit, a space or two emoji', () {
    for (final no in [
      '', ' ', 'a', '1', '#', 'fire', '🎉🎉', '🎉 ', '🎉a', '🇺', '🇺🇸🇬🇧', //
      '🏽', '\u200D', '\uFE0F', '👨‍', '🎉\n', '\u202E', '${'👨‍' * 12}👨',
    ]) {
      expect(isOneEmoji(no), isFalse, reason: '"$no"');
    }
  });
}
