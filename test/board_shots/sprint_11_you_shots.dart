// Sprint 11 · You: your profile and its edit, Settings with its two
// sheets and the pushes-off banner, and the calendar feed with its
// new-link sheet. Sprint 16's profile in three groups.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../features/calendar_feed/calendar_feed_kit.dart'
    show openFeed, tapNewLink;
import '../features/settings/settings_test_kit.dart'
    show actionRow, openSettings, tapAndSettle;
import '../features/you/you_test_kit.dart' show editButton, openYouFromHome;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// Sam's pay links: Venmo and Cash App, no Zelle.
const _samLinks = PayLinks(venmo: 'sam', cashApp: 'sam');

/// Sam's profile, from Home's top bar; in three groups with [groups].
Future<void> _you(WidgetTester tester, {bool groups = false}) async {
  final world = BoardWorld(moreGroups: groups);
  world.money.putPayLinks(sam.id, _samLinks);
  await world.pump(tester, withGroups: groups);
  await openYouFromHome(tester);
}

/// Jordan's Settings, Jordan not the group's owner, with the phone's
/// pushes as [pushes] says.
Future<void> _settings(
  WidgetTester tester, {
  PushPermissionState pushes = PushPermissionState.allowed,
}) async {
  await BoardWorld(me: jordan).pump(tester, pushes: pushes);
  await openSettings(tester);
}

/// Settings scrolled to its end, Sign out and Delete account at the
/// foot. The version line under them stays out of sight, so the shot
/// holds from one release to the next.
Future<void> _settingsEnd(WidgetTester tester) async {
  await _settings(tester);
  await Scrollable.ensureVisible(
    tester.element(actionRow(strings.settingsDeleteAccount)),
    alignment: 1,
  );
  await tester.pumpAndSettle();
}

/// Jordan's calendar feed, over Settings.
Future<void> _feed(WidgetTester tester) async {
  await BoardWorld(me: jordan).pump(tester);
  await openFeed(tester);
}

final sprint11YouShots = [
  BoardShot(board: 'MvpYou', dark: 'DarkYou', open: _you),
  BoardShot(
    board: 'MvpYouEdit',
    dark: 'DarkYouEdit',
    open: (tester) async {
      await _you(tester);
      await tester.tap(editButton);
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(board: 'MvpSettings', dark: 'DarkSettings', open: _settings),
  BoardShot(
    board: 'MvpSettingsEnd',
    dark: 'DarkSettingsEnd',
    open: _settingsEnd,
  ),
  BoardShot(
    board: 'MvpSettingsOff',
    dark: 'DarkSettingsOff',
    open: (tester) => _settings(tester, pushes: PushPermissionState.blocked),
  ),
  BoardShot(
    board: 'MvpSettingsSignOut',
    dark: 'DarkSettingsSignOut',
    open: (tester) async {
      await _settingsEnd(tester);
      await tapAndSettle(tester, actionRow(strings.settingsSignOut));
    },
  ),
  BoardShot(
    board: 'MvpSettingsDelete',
    dark: 'DarkSettingsDelete',
    open: (tester) async {
      await _settingsEnd(tester);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
    },
  ),
  BoardShot(board: 'MvpCalFeed', dark: 'DarkCalFeed', open: _feed),
  BoardShot(
    board: 'MvpCalFeedNew',
    dark: 'DarkCalFeedNew',
    open: (tester) async {
      await _feed(tester);
      await tapNewLink(tester);
    },
  ),
  BoardShot(
    board: 'V2You',
    dark: 'DarkV2You',
    open: (tester) => _you(tester, groups: true),
  ),
];
