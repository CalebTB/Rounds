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
  // The Buy screen, the one place that says what Rounds+ brings, and the
  // thank-you it turns into.
  'plusBuyTitle': 'lib/features/plus/buy/buy_header.dart',
  'plusBuyGetYearly': 'lib/features/plus/buy/buy_button.dart',
  'plusBuyGetMonthly': 'lib/features/plus/buy/buy_button.dart',
  'plusBuyTurningOn': 'lib/features/plus/buy/buy_button.dart',
  'plusBuyRenewsYearly': 'lib/features/plus/buy/buy_small_print.dart',
  'plusBuyRenewsMonthly': 'lib/features/plus/buy/buy_small_print.dart',
  'plusBuyNoneFound': 'lib/features/plus/buy/buy_notes.dart',
  'plusBuySlowDetail': 'lib/features/plus/buy/buy_notes.dart',
  'plusBuyPendingDetail': 'lib/features/plus/buy/buy_notes.dart',
  'plusBuyTaken': 'lib/features/plus/buy/buy_notes.dart',
  'plusBuyTakenYou': 'lib/features/plus/buy/buy_notes.dart',
  'plusBuyTakenAlready': 'lib/features/plus/buy/buy_notes.dart',
  'plusBuyThanksWho': 'lib/features/plus/buy/thanks_view.dart',
  'plusBuyThanksFoot': 'lib/features/plus/buy/thanks_view.dart',
  'plusBuyRestored': 'lib/features/plus/buy/buy_screen.dart',
  // Group settings' one plain row: the only Rounds+ a free group reads
  // outside the Buy screen (plus-1).
  'plusPassRow': 'lib/features/plus/manage/plus_row.dart',
  // The same row in a group that has it, and the line once it has ended.
  'plusPassRowYouRenews': 'lib/features/plus/manage/plus_row_words.dart',
  'plusPassRowOtherRenews': 'lib/features/plus/manage/plus_row_words.dart',
  'plusPassEndedOn': 'lib/features/plus/manage/plus_ended_line.dart',
  'plusPassEnded': 'lib/features/plus/manage/plus_ended_line.dart',
  'plusPassRenew': 'lib/features/plus/manage/plus_ended_line.dart',
  // The pass page, which only a group with Rounds+ has.
  'plusPassTitle': 'lib/features/plus/pass_page/pass_title.dart',
  'plusPassIsOnYou': 'lib/features/plus/pass_page/pass_buyer_card.dart',
  'plusPassIsOnName': 'lib/features/plus/pass_page/pass_buyer_card.dart',
  'plusPassIsOnNobody': 'lib/features/plus/pass_page/pass_buyer_card.dart',
  'plusPassRenews': 'lib/features/plus/pass_page/pass_details.dart',
  'plusPassManageDetail': 'lib/features/plus/pass_page/pass_details.dart',
  'plusPassKeep': 'lib/features/plus/pass_page/pass_details.dart',
  'plusPassKeepDetail': 'lib/features/plus/pass_page/pass_details.dart',
  'plusPassGraceDetail': 'lib/features/plus/pass_page/pass_view.dart',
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
