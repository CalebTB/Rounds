// Photos piece 2 · Part C · Covers on Home, on the Events tab and in the
// event form, on the boards' sample world. Covers are free for every
// group; Last weekend, and the count of photos on a past event, are a
// group with Rounds+'s. The pictures are `photo_shot_kit.dart`'s.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/event_form/event_cover_row.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/photos/data/photo_album.dart';

import '../features/event_form/event_form_support.dart'
    show openCreate, openEdit;
import '../features/events/events_support.dart' show central;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart' hide alex, casey, jordan, morgan, riley, sam, taylor;
import 'event_board.dart';
import 'photo_shot_kit.dart';
import 'sprint_02_events_shots.dart';
import 'sprint_05_events_shots.dart' show openPastEvents, pastEventsWorld;

/// Home over [world], its photos drawn as pictures.
Future<void> _home(WidgetTester tester, BoardWorld world) async {
  await loadShotPictures(tester);
  await world.pump(tester, photoImages: shotPicture);
}

/// The boards' world with a cover on Friendsgiving when [next], and one on
/// the Holiday party.
BoardWorld _covered({bool next = true}) {
  final world = BoardWorld();
  final ids = world.ids!;
  if (next) world.photos.cover(ids.friendsgiving, 'c1', add: true);
  world.photos.cover(ids.holiday, 'c2', add: true);
  return world;
}

/// [count] photos on [eventId] as the group's album has them, the newest
/// its cover.
AlbumEvent _album(String eventId, String title, int count, String cover) =>
    AlbumEvent(
      eventId: eventId,
      title: title,
      start: null,
      photoCount: count,
      newest: [photoOf(cover, eventId: eventId, isCover: true)],
    );

Finder get _coverRow => find.byType(EventCoverRow);

/// The form with its Event cover row in sight.
Future<void> _showRow(WidgetTester tester) async {
  await still(tester);
  await tester.ensureVisible(_coverRow);
  await tester.pumpAndSettle();
}

/// Create event as MvpCreate fills it in, with the phone's photos ready to
/// hand one over.
Future<void> _create(WidgetTester tester) async {
  final files = await loadShotPictures(tester);
  final world = BoardWorld(events: false, money: false);
  await world.pump(
    tester,
    photoImages: shotPicture,
    photoPicker: FakePhotoPicker(photo: files[1]),
  );
  await openCreate(tester);
  await fillNewEvent(
    tester,
    name: 'Friendsgiving',
    hour: '5',
    place: 'Jordan’s place',
    address: '214 Maple Street, Springfield',
  );
  await _showRow(tester);
}

final photos2CoverTabsShots = [
  BoardShot(
    board: 'V2HomeUpNextCover',
    dark: 'DarkV2HomeUpNextCover',
    open: (tester) => _home(tester, _covered()),
  ),
  BoardShot(
    board: 'V2HomeOnNow',
    dark: 'DarkV2HomeOnNow',
    open: (tester) {
      final world = _covered();
      world.clock.current = world.clock.current.add(
        const Duration(hours: 5, minutes: 30),
      );
      return _home(tester, world);
    },
  ),
  BoardShot(
    board: 'V2HomeCoverMixed',
    dark: 'DarkV2HomeCoverMixed',
    open: (tester) => _home(tester, _covered(next: false)),
  ),
  BoardShot(
    board: 'V2HomeCover',
    dark: 'DarkV2HomeCover',
    open: (tester) async {
      final world = BoardWorld();
      final potluck = world.add(
        'Potluck night',
        central(const CalendarDay(2026, 11, 21), 18),
        answers: {for (final p in testPeople) p: RsvpResponse.going},
      );
      world.events.putAnswer(potluck, riley.id, RsvpResponse.going, guests: 1);
      world.photos
        ..passes = {world.groupId: withPlus}
        ..cover(potluck, 'c1', add: true)
        ..albums = {
          world.groupId: PhotoAlbum([
            _album(potluck, 'Potluck night', 18, 'c1'),
          ]),
        };
      await _home(tester, world);
    },
  ),
  BoardShot(
    board: 'V2EventsCovers',
    dark: 'DarkV2EventsCovers',
    open: (tester) async {
      await _home(tester, _covered()..addTabExtras());
      await openEventsTab(tester);
    },
  ),
  BoardShot(
    board: 'V2EventsPastCover',
    dark: 'DarkV2EventsPastCover',
    open: (tester) async {
      final (:world, :bonfire, :lake) = pastEventsWorld();
      world.photos
        ..passes = {world.groupId: withPlus}
        ..cover(bonfire, 'c1', add: true)
        ..cover(lake, 'c2', add: true)
        ..albums = {
          world.groupId: PhotoAlbum([
            _album(bonfire, 'Bonfire night', 24, 'c1'),
            _album(lake, 'Lake day', 11, 'c2'),
          ]),
        };
      await _home(tester, world);
      await openPastEvents(tester);
    },
  ),
  BoardShot(board: 'V2CreateCover', dark: 'DarkV2CreateCover', open: _create),
  BoardShot(
    board: 'V2CreateCovered',
    dark: 'DarkV2CreateCovered',
    open: (tester) async {
      await _create(tester);
      await tester.tap(
        find.descendant(
          of: _coverRow,
          matching: find.text(strings.eventCoverAdd),
        ),
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2EditCovered',
    dark: 'DarkV2EditCovered',
    open: (tester) async {
      await loadShotPictures(tester);
      final board = FriendsgivingBoard(me: jordan);
      board.world.photos
        ..passes = {board.world.groupId: withPlus}
        ..cover(board.id, 'c1', add: true);
      await board.pump(tester, photoImages: shotPicture);
      await openEdit(tester, board.id, tab: AppRoutes.events);
      await _showRow(tester);
    },
  ),
];
