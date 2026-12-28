// A free group never sees Rounds+ outside the Buy screen (hidden-1; Caleb,
// Dec 27, 2026: "only the buy screen of Rounds+ will show what it has to
// offer, never the app while using it for planning"). This lists every
// sentence in the strings file that says Rounds+ or Renew, who sees it, and
// the one file that may show it. A new one, or one shown somewhere new,
// fails here until it is put on the list on purpose.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Each sentence's name in `app_en.arb`, and where it may show.
const _mayShow = {
  // A person in a group with Rounds+: the line under the app icons.
  'appIconFoot': 'lib/features/app_icon/app_icon_view.dart',
  // The owner of a group with Rounds+: the note under the themes.
  'groupThemeFoot': 'lib/features/group_theme/group_theme_view.dart',
  // A group whose Rounds+ ended, over the photos it keeps.
  'photosLockedEndedOn': 'lib/features/photos/locked/photos_lapsed_line.dart',
  'photosLockedEnded': 'lib/features/photos/locked/photos_lapsed_line.dart',
  // A group whose Rounds+ ran out while a photo was on its way up.
  'photosEventCantAddEnded':
      'lib/features/photos/event/event_photos_status.dart',
  // The crew chat of a group whose Rounds+ ended: what is locked, and what
  // is about to be deleted.
  'limitsChatLocked': 'lib/features/chat/chat_locked_line.dart',
  'limitsChatClearing': 'lib/features/chat/chat_line_words.dart',
  // The one who pays Apple for a group's Rounds+, on their way out of the
  // group, or deleting it or their account (plus-1 Part D).
  'plusLeavingDetail': 'lib/features/plus/leaving/group_charging_notice.dart',
  'plusLeavingDetailKeeps':
      'lib/features/plus/leaving/group_charging_notice.dart',
  'plusLeavingAccountDetail':
      'lib/features/plus/leaving/account_charging_notice.dart',
  // The person who paid for a group's Rounds+: what it cost, on the split
  // screen, and a renewal's card on Home (plus-3 Part B).
  'passSplitFor': 'lib/features/pass_split/pass_split_total.dart',
  'passSplitNote': 'lib/features/pass_split/pass_split_people.dart',
  'passSplitRenewedToday': 'lib/features/pass_split/pass_split_words.dart',
  'passSplitRenewedYesterday': 'lib/features/pass_split/pass_split_words.dart',
  'passSplitRenewedOn': 'lib/features/pass_split/pass_split_words.dart',
};

/// The pushes that say it. `send-push` sends them, and only to a group with
/// Rounds+, so no file in the app may show one.
const _onlySent = {
  // Everyone in a split of the pass but the buyer (plus-3 Part N).
  'pushPassSplitBody',
};

final _saysIt = RegExp(r'rounds\s*\+|\brenew', caseSensitive: false);

void main() {
  final strings =
      jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
          as Map<String, dynamic>;

  test('only the listed sentences say Rounds+ or Renew', () {
    expect(
      {
        for (final MapEntry(:key, :value) in strings.entries)
          if (!key.startsWith('@') && _saysIt.hasMatch(value as String)) key,
      },
      {..._mayShow.keys, ..._onlySent},
    );
  });

  test('each shows only where the list says', () {
    final names = [..._mayShow.keys, ..._onlySent];
    final shown = {for (final name in names) name: <String>{}};
    final name = RegExp('\\b(${names.join('|')})\\b');
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.startsWith('lib/l10n/')) continue;
      for (final use in name.allMatches(file.readAsStringSync())) {
        shown[use.group(1)]!.add(path);
      }
    }
    expect(shown, {
      for (final MapEntry(:key, :value) in _mayShow.entries) key: {value},
      for (final name in _onlySent) name: <String>{},
    });
  });
}
