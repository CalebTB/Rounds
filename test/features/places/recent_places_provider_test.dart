// What the Where sheet is offered for a group: the phone's copy first,
// then the server's places, one of each, five at most, without the ones
// taken off the list on this phone.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/theme/place_amounts.dart';
import 'package:rounds/features/places/places_providers.dart';
import 'package:rounds/features/places/recent_places_repository.dart';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/events/event_start.dart';

import '../event_form/event_form_support.dart';
import 'places_support.dart';

/// Every value the provider gives for [world]'s group, until it is done.
Future<List<List<String>>> offered(PlacesWorld world) async {
  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(world.auth),
      recentPlacesRepositoryProvider.overrideWithValue(world.places),
      placesMemoryProvider.overrideWithValue(world.memory),
    ],
  );
  addTearDown(container.dispose);
  final given = <List<String>>[];
  container.listen(recentPlacesProvider(world.groupId), (_, now) {
    if (now case AsyncData(:final value)) {
      given.add([for (final place in value) place.title]);
    }
  }, fireImmediately: true);
  // Long enough for the copy, the read and the write to pass.
  for (var turn = 0; turn < 20; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
  return given;
}

void main() {
  late PlacesWorld world;
  (String, String) mine() => (sam.id, world.groupId);

  setUp(() => world = PlacesWorld());

  test('gives the group’s places, the most recently used first, and keeps '
      'them on the phone', () async {
    world.addBoardPlaces();
    expect(await offered(world), [
      [for (final place in boardPlaces) place.name],
    ]);
    expect(world.places.asked.single, (
      groupId: world.groupId,
      limit: PlaceAmounts.eventsRead,
    ));
    expect(
      [for (final kept in world.memory.kept[mine()]!) kept.title],
      [for (final place in boardPlaces) place.name],
    );
  });

  test('gives five at most, and keeps more than that on the phone', () async {
    for (var n = 1; n <= 8; n++) {
      world.addEventAt('Place $n');
    }
    expect(await offered(world), [
      ['Place 8', 'Place 7', 'Place 6', 'Place 5', 'Place 4'],
    ]);
    expect(world.memory.kept[mine()], hasLength(8));
  });

  test('gives one of each place, where its newest event puts it', () async {
    world
      ..addEventAt('The Alibi', address: '40 Dock Road')
      ..addEventAt('The Wall')
      ..addEventAt('the alibi', address: '40 dock road');
    expect(await offered(world), [
      ['the alibi', 'The Wall'],
    ]);
  });

  test(
    'gives the phone’s copy at once, then what the server has now',
    () async {
      world
        ..memory.kept[mine()] = [place('The Wall'), place('Riverside Park')]
        ..addEventAt('The Alibi');
      expect(await offered(world), [
        ['The Wall', 'Riverside Park'],
        ['The Alibi'],
      ]);
    },
  );

  test('waits for the server when the copy is empty', () async {
    world
      ..memory.kept[mine()] = const []
      ..addEventAt('The Alibi');
    expect(await offered(world), [
      ['The Alibi'],
    ]);
  });

  test('gives none for a group with no places', () async {
    expect(await offered(world), [<String>[]]);
    expect(world.memory.kept[mine()], isEmpty);
  });

  test('leaves the copy standing when the server can’t be read', () async {
    world
      ..memory.kept[mine()] = [place('The Wall')]
      ..places.failure = const PlacesFailure();
    expect(await offered(world), [
      ['The Wall'],
    ]);
    expect(world.memory.kept[mine()], [place('The Wall')]);
  });

  test('gives none when the server can’t be read and nothing is kept, '
      'rather than failing', () async {
    world.places.failure = const PlacesFailure();
    expect(await offered(world), [<String>[]]);
    expect(world.memory.kept[mine()], isNull);
  });

  test('gives only the copy while the server is still being read', () async {
    world
      ..memory.kept[mine()] = [place('The Wall')]
      ..places.hold = Completer<void>()
      ..addEventAt('The Alibi');
    expect(await offered(world), [
      ['The Wall'],
    ]);
  });

  group('a place taken off the list on this phone', () {
    setUp(() => world.addBoardPlaces());

    String keyOf(String name) => place(
      name,
      address: boardPlaces.firstWhere((p) => p.name == name).address,
    ).key;

    test('is left out, of the copy and of the server’s places, and the '
        'rest stay in order', () async {
      world.memory
        ..off[mine()] = {keyOf('The Alibi'): world.clock.now()}
        ..kept[mine()] = [
          place('The Alibi', address: '40 Dock Road, Springfield'),
          place('The Wall', address: '88 Canal Street, Springfield'),
        ];
      expect(await offered(world), [
        ['The Wall'],
        ['Jordan’s place', 'Sam’s backyard', 'The Wall', 'Riverside Park'],
      ]);
    });

    test('lets the next place step up into the five', () async {
      world
        ..addEventAt('Place six')
        ..addEventAt('Place seven')
        ..memory.off[mine()] = {keyOf('Jordan’s place'): world.clock.now()};
      expect(await offered(world), [
        ['Place seven', 'Place six', 'The Alibi', 'Sam’s backyard', 'The Wall'],
      ]);
    });

    test('comes back once an event is made at it after that', () async {
      world.memory.off[mine()] = {keyOf('The Alibi'): world.clock.now()};
      world.events.addEvent(
        groupId: world.groupId,
        creatorId: sam.id,
        title: 'Back at the Alibi',
        start: const StartsOn(december12),
        placeName: 'The Alibi',
        address: '40 Dock Road, Springfield',
        createdAt: world.clock.now().add(const Duration(minutes: 1)),
      );
      expect((await offered(world)).single.first, 'The Alibi');
    });

    test('is still on the list for someone else on another phone', () async {
      world.memory.off[(testPeople[1].id, world.groupId)] = {
        keyOf('The Alibi'): world.clock.now(),
      };
      expect((await offered(world)).single, contains('The Alibi'));
    });
  });

  test('gives none to nobody signed in, and asks nothing', () async {
    world.addBoardPlaces();
    world.auth.current = null;
    expect(await offered(world), [<String>[]]);
    expect(world.places.asked, isEmpty);
  });
}
