// What's new piece 1 · The preview (the join): the deck over Sam's Home
// on its first window, its second, and Also new; the one-card window of
// a fixes release; the deck at the largest text size; and Settings with
// the What's new row. The deck is opened as the Settings row opens it,
// at once, since how the deck reaches the screen (in place under the
// launch at a cold start, rising from Settings) plays no part in how it
// looks once it is there. Settings is Sam's, as the board's is,
// scrolled to its end.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/whats_new/release_cards.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';
import 'package:rounds/features/whats_new/whats_new_opener.dart';

import '../features/settings/settings_test_kit.dart'
    show actionRow, openSettings;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// The 1.6 cards over Sam's Home, at [textScale] times the text size,
/// moved on [nexts] windows.
Future<void> _deck(
  WidgetTester tester, {
  WhatsNewRelease? release,
  int nexts = 0,
  double textScale = 1,
}) async {
  await BoardWorld().pump(tester, textScale: textScale);
  unawaited(
    const WhatsNewOpener().open(
      tester.element(find.byType(AppTabBar)),
      release ?? currentRelease()!,
      fromSettings: true,
    ),
  );
  await tester.pumpAndSettle();
  for (var i = 0; i < nexts; i++) {
    await tester.tap(find.text(strings.whatsNewNext));
    await tester.pumpAndSettle();
  }
}

/// A fixes release with one card, as `V2WhatsNewOne` draws it: 1.7's
/// overline over 1.6's Plans from a message card.
WhatsNewRelease _oneCard() => WhatsNewRelease(
  version: '1.7.0',
  cards: [
    currentRelease()!.cards.firstWhere((card) => card.id == 'plansFromMessage'),
  ],
);

final whatsNew1Shots = [
  BoardShot(board: 'V2WhatsNew', dark: 'DarkV2WhatsNew', open: _deck),
  BoardShot(
    board: 'V2WhatsNewCard',
    dark: 'DarkV2WhatsNewCard',
    open: (tester) => _deck(tester, nexts: 1),
  ),
  BoardShot(
    board: 'V2WhatsNewAlso',
    dark: 'DarkV2WhatsNewAlso',
    open: (tester) => _deck(tester, nexts: 4),
  ),
  BoardShot(
    board: 'V2WhatsNewOne',
    dark: 'DarkV2WhatsNewOne',
    open: (tester) => _deck(tester, release: _oneCard()),
  ),
  BoardShot(
    board: 'V2WhatsNewLarge',
    dark: 'DarkV2WhatsNewLarge',
    open: (tester) => _deck(tester, textScale: largestTextScale),
  ),
  BoardShot(
    board: 'V2SettingsWhatsNew',
    dark: 'DarkV2SettingsWhatsNew',
    open: (tester) async {
      await BoardWorld().pump(tester, pushes: PushPermissionState.allowed);
      await openSettings(tester);
      // Scrolled to its end, as the board is. The version line under
      // Delete account stays out of sight, so the shot holds from one
      // release to the next, as MvpSettingsEnd's does.
      await Scrollable.ensureVisible(
        tester.element(actionRow(strings.settingsDeleteAccount)),
        alignment: 1,
      );
      await tester.pumpAndSettle();
    },
  ),
];
