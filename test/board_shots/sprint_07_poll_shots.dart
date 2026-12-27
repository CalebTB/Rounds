// Sprint 7 · Find a date: the New event sheet, Start a poll empty and
// filled in, Game night's poll as a friend votes on it and as its host
// picks the day, the pick's sheet and its toast, and everyone's answers
// over three and five days.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../features/event_form/event_form_support.dart'
    show addressField, nameField, placeField, tapShown, timeRow, type;
import '../features/poll/poll_test_kit.dart'
    show PollWorld, buttonLabelled, letToastLand, openEvent;
import '../features/poll_form/poll_form_support.dart' show addTile, openPoll;
import '../support/app_harness.dart';
import '../support/fake_event_photos.dart';
import '../support/wheels.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart';

/// A day in December 2026.
CalendarDay _december(int day) => CalendarDay(2026, 12, day);

/// Game night's three days, and the five of the wider grid.
final _three = [_december(4), _december(5), _december(11)];
final _five = [
  _december(4),
  _december(5),
  _december(6),
  _december(11),
  _december(13),
];

/// Sam's Game night, seen by [me], everyone but Alex answered: four can
/// on Friday, five on Saturday and three on Friday the 11th over [_three];
/// over [_five] when [five].
({PollWorld world, String id}) _gameNight(TestPerson me, {bool five = false}) {
  final world = PollWorld(me);
  final id = world.gameNight(days: five ? _five : _three);
  world.votes(
    id,
    five
        ? {
            jordan: [true, true, false, true, false],
            riley: [false, true, true, false, true],
            casey: [true, true, false, false, true],
            morgan: [true, false, true, false, false],
            taylor: [false, true, false, true, true],
          }
        : {
            jordan: [true, true, true],
            riley: [false, true, false],
            casey: [true, true, false],
            morgan: [true, false, false],
            taylor: [false, true, true],
          },
  );
  return (world: world, id: id);
}

/// Game night's page in Events, as [me] sees it.
Future<void> _poll(WidgetTester tester, TestPerson me) async {
  final (:world, :id) = _gameNight(me);
  await world.pump(tester, eventPhotos: FakeEventPhotos.free());
  await openEvent(tester, id);
}

/// Sam's Game night with Saturday's Pick tapped, its sheet up.
Future<void> _pick(WidgetTester tester) async {
  await _poll(tester, sam);
  await tester.tap(buttonLabelled(strings.pollPick).first);
  await tester.pumpAndSettle();
}

/// Everyone's answers over Game night's page, seen by Sam.
Future<void> _answers(WidgetTester tester, {bool five = false}) async {
  final (:world, :id) = _gameNight(sam, five: five);
  await world.pump(tester, eventPhotos: FakeEventPhotos.free());
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.answersOn(AppRoutes.events, id));
  await tester.pumpAndSettle();
}

/// Start a poll over the Events tab, the keyboard away.
Future<void> _newPoll(WidgetTester tester) async {
  await BoardWorld(events: false, money: false).pump(tester);
  await openPoll(tester, tab: AppRoutes.events);
  await still(tester);
}

/// Offers a day: the Add tile, the wheel turned to December's [day]
/// unless it opens on it, then Done.
Future<void> _offer(WidgetTester tester, String? day) async {
  await tapShown(tester, addTile);
  if (day != null) {
    await turnTo(tester, strings.wheelMonthLabel, 'December');
    await turnTo(tester, strings.wheelDayLabel, day);
  }
  await tester.tap(find.text(strings.monthPickerDone));
  await tester.pumpAndSettle();
}

final sprint07PollShots = [
  BoardShot(
    board: 'MvpNew',
    dark: 'DarkNew',
    open: (tester) async {
      await eventsTab(tester);
      await tester.tap(
        find
            .descendant(
              of: find.byType(AppTopBar),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is AppIconButton && widget.icon == AppIcons.plus,
              ),
            )
            .hitTestable(),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(board: 'MvpPollNewEmpty', dark: 'DarkPollNewEmpty', open: _newPoll),
  BoardShot(
    board: 'MvpPollNew',
    dark: 'DarkPollNew',
    open: (tester) async {
      await _newPoll(tester);
      await type(tester, nameField, 'Game night');
      await _offer(tester, '4');
      await _offer(tester, null);
      await _offer(tester, '11');
      await tapShown(tester, timeRow);
      await turnTo(tester, strings.wheelHourLabel, '7');
      await tester.tap(find.bySemanticsLabel(strings.wheelNextField));
      await tester.pumpAndSettle();
      await type(tester, placeField, 'Sam’s');
      await type(tester, addressField, '88 Orchard Lane, Springfield');
      await tester.tap(find.text(strings.eventFormWhereDone));
      await tester.pumpAndSettle();
      await still(tester);
    },
  ),
  BoardShot(
    board: 'MvpPoll',
    dark: 'DarkPoll',
    open: (tester) => _poll(tester, alex),
  ),
  BoardShot(
    board: 'MvpPollHost',
    dark: 'DarkPollHost',
    open: (tester) => _poll(tester, sam),
  ),
  BoardShot(board: 'MvpPollPick', dark: 'DarkPollPick', open: _pick),
  BoardShot(
    board: 'MvpPollSet',
    dark: 'DarkPollSet',
    open: (tester) async {
      await _pick(tester);
      await tester.tap(find.text(strings.pollPickConfirm));
      await letToastLand(tester);
    },
  ),
  BoardShot(board: 'MvpPollGrid', dark: 'DarkPollGrid', open: _answers),
  BoardShot(
    board: 'MvpPollGridFive',
    dark: 'DarkPollGridFive',
    open: (tester) => _answers(tester, five: true),
  ),
];
