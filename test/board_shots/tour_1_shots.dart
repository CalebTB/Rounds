// Tour piece 1 · The tour (the join): the offer over a starter's Home,
// the nine stops over Sam's full group, a stop at the largest text size
// on a small phone, and Settings with the Take the tour row.
//
// The stops come from a real run of the tour, started from Home as Show
// me starts it and moved on with Next, so each golden is the stop as the
// app draws it at rest (tour-1 plan, Decided 15). Sam's group has its
// circles and a crew chat with two unread messages, and the Holiday party
// on Home waits on Sam's answer, so all nine stops show, as for a joiner.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/tour/offer/tour_offer_window.dart';
import 'package:rounds/features/tour/tour_providers.dart';
import 'package:rounds/features/tour/tour_runner.dart';

import '../features/events/events_support.dart' show saturday;
import '../features/settings/settings_test_kit.dart'
    show actionRow, openSettings;
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_chat_repository.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_time_zone.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// V2TourLarge's phone: 375x667, a 20 pt status bar and no home
/// indicator.
const _smallPhone = Phone(
  'phone 375x667',
  Size(375, 667),
  FakeViewPadding(top: 20),
);

/// Sam's full group, with Climbers and Book club but none of their plans
/// (so Home's Coming up keeps the Holiday party, which waits on Sam, as
/// V2TourStopLow draws it), and a crew chat Alex and Jordan have written
/// in since Sam last read it.
BoardWorld _samsGroup() {
  final world = BoardWorld();
  world.circles
    ..addCircle(
      groupId: world.groupId,
      name: 'Climbers',
      creatorId: sam.id,
      memberIds: [jordan.id, alex.id, riley.id],
    )
    ..addCircle(
      groupId: world.groupId,
      name: 'Book club',
      creatorId: jordan.id,
      memberIds: [sam.id, casey.id],
    );
  final chat = FakeChatRepository(
    caller: () => world.auth.current?.id,
    now: () => world.clock.now().toUtc(),
  );
  final key = ChatRoom.group(world.groupId).storageKey;
  DateTime at(int hour, int minute) =>
      FakeTimeZone.central.momentAt(saturday, ClockTime(hour, minute));
  chat.addText(
    key,
    authorId: alex.id,
    body: 'Who’s around this weekend?',
    sentAt: at(11, 30),
  );
  chat.addText(
    key,
    authorId: jordan.id,
    body: 'Anyone up for bowling Friday?',
    sentAt: at(11, 40),
  );
  world.chat = chat;
  return world;
}

/// Sam's group on Home, at [textScale] times the text size on [phone],
/// with the tour started as Show me starts it and moved on to stop
/// [stop] (from 1), settled.
Future<void> _stop(
  WidgetTester tester,
  int stop, {
  double textScale = 1,
  Phone phone = everydayPhone,
}) async {
  await _samsGroup().pump(tester, textScale: textScale, phone: phone);
  final home = tester.element(find.byType(HomeScreen));
  unawaited(
    ProviderScope.containerOf(
      home,
      listen: false,
    ).read(tourRunnerProvider).start(home, from: TourStart.offer),
  );
  await tester.pumpAndSettle();
  for (var i = 1; i < stop; i++) {
    await tester.tap(find.text(strings.tourNext).hitTestable());
    await tester.pumpAndSettle();
  }
}

/// The offer over Sam's Home, alone in The Usuals, as it stands in place
/// at a cold start.
Future<void> _offer(WidgetTester tester) async {
  final auth = FakeAuth.signedInAs(sam);
  final crew = FakeCrewRepository(caller: () => auth.current?.id);
  crew.addGroup(name: 'The Usuals', members: [sam.id]);
  await pumpApp(tester, auth: auth, crew: crew);
  final home = tester.element(find.byType(HomeScreen));
  unawaited(
    ProviderScope.containerOf(
      home,
      listen: false,
    ).read(tourOfferOpenerProvider).open(home, AfterHomeDoor.coldStart),
  );
  await tester.pumpAndSettle();
  expect(find.byType(TourOfferWindow), findsWidgets);
}

final tour1Shots = [
  BoardShot(board: 'V2TourOffer', dark: 'DarkV2TourOffer', open: _offer),
  BoardShot(
    board: 'V2TourStopGroups',
    dark: 'DarkV2TourStopGroups',
    open: (tester) => _stop(tester, 1),
  ),
  BoardShot(
    board: 'V2TourStopBell',
    dark: 'DarkV2TourStopBell',
    open: (tester) => _stop(tester, 2),
  ),
  BoardShot(
    board: 'V2TourStop',
    dark: 'DarkV2TourStop',
    open: (tester) => _stop(tester, 3),
  ),
  BoardShot(
    board: 'V2TourStopLow',
    dark: 'DarkV2TourStopLow',
    open: (tester) => _stop(tester, 4),
  ),
  BoardShot(
    board: 'V2TourStopEvents',
    dark: 'DarkV2TourStopEvents',
    open: (tester) => _stop(tester, 5),
  ),
  BoardShot(
    board: 'V2TourStopTab',
    dark: 'DarkV2TourStopTab',
    open: (tester) => _stop(tester, 6),
  ),
  BoardShot(
    board: 'V2TourStopCrewChat',
    dark: 'DarkV2TourStopCrewChat',
    open: (tester) => _stop(tester, 7),
  ),
  BoardShot(
    board: 'V2TourStopCircles',
    dark: 'DarkV2TourStopCircles',
    open: (tester) => _stop(tester, 8),
  ),
  BoardShot(
    board: 'V2TourStopLast',
    dark: 'DarkV2TourStopLast',
    open: (tester) => _stop(tester, 9),
  ),
  BoardShot(
    board: 'V2TourLarge',
    dark: 'DarkV2TourLarge',
    open: (tester) =>
        _stop(tester, 3, textScale: largestTextScale, phone: _smallPhone),
  ),
  BoardShot(
    board: 'V2SettingsTour',
    dark: 'DarkV2SettingsTour',
    open: (tester) async {
      await BoardWorld().pump(tester, pushes: PushPermissionState.allowed);
      await openSettings(tester);
      // Scrolled to its end, as the board is, with the version line out
      // of sight, as V2SettingsWhatsNew's is.
      await Scrollable.ensureVisible(
        tester.element(actionRow(strings.settingsDeleteAccount)),
        alignment: 1,
      );
      await tester.pumpAndSettle();
    },
  ),
];
