// Photos piece 2 · Part A · The cards Rounds posts in an event's chat:
// Bonfire night's, last night, asking for photos the morning after and
// counting them, and the last call three days before the chat clears, as
// Alex reads it in a group with Rounds+. As on the other photo shots, the
// boards' Priya is Casey and their Marcus is Morgan.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/event_start.dart';

import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, jordan, riley, sam, zone;
import '../support/fake_group_limits_repository.dart';
import 'board_shot.dart';
import 'board_world.dart' show casey, morgan;
import 'photo_shot_kit.dart' show loadShotPictures, shotPhotos, shotPicture;

const _id = 'bonfire';

/// Bonfire night's chat at [now], with [card] posted at 10 AM on [day] and
/// [photos] on the event, from [by] in turn.
ChatWorld _bonfireChat({
  required DateTime now,
  required DateTime posted,
  required ChatPhotoCard card,
  int photos = 0,
  List<TestPerson>? by,
}) {
  final world = ChatWorld(alex);
  world.clock.current = now;
  world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
  world.events.addEvent(
    id: _id,
    groupId: world.groupId,
    creatorId: sam.id,
    title: 'Bonfire night',
    start: StartsAt(central(10, 17, 19)),
    dayZone: zone,
  );
  world.eventPhotos.byEvent = {_id: shotPhotos(_id, photos, by: by)};
  world.chat.addMessage(
    ChatMessage(
      id: 'photos',
      room: const ChatRoom.event(_id),
      kind: ChatMessageKind.photos,
      body: '',
      sentAt: posted.toUtc(),
      card: card,
    ),
  );
  return world;
}

/// [world]'s chat open, all of it read, its photos drawn as pictures.
Future<void> _open(WidgetTester tester, ChatWorld world) async {
  world.chat.readAt[_id] = world.clock.current;
  world.photoImages = shotPicture;
  await loadShotPictures(tester);
  await world.open(tester, _id);
}

/// The night itself, as the ask's board has it above the card.
void _lastNight(ChatWorld world) => world
  ..say(
    _id,
    jordan,
    'I smell like a campfire and I regret nothing.',
    central(10, 17, 23, 48),
  )
  ..say(_id, alex, 'Best one yet.', central(10, 17, 23, 52));

final photos2AskShots = [
  BoardShot(
    board: 'V2ChatPhotoAsk',
    dark: 'DarkV2ChatPhotoAsk',
    open: (tester) async {
      final world = _bonfireChat(
        now: central(10, 18, 10, 5),
        posted: central(10, 18, 10),
        card: const ChatPhotoAskCard(night: true),
      );
      _lastNight(world);
      await _open(tester, world);
    },
  ),
  BoardShot(
    board: 'V2ChatPhotoCount',
    dark: 'DarkV2ChatPhotoCount',
    open: (tester) async {
      final world = _bonfireChat(
        now: central(10, 18, 10, 30),
        posted: central(10, 18, 10),
        card: const ChatPhotoAskCard(night: true),
        photos: 14,
        by: [sam, jordan, riley, casey, alex],
      );
      world
        ..say(
          _id,
          casey,
          'The marshmallow one. Framing it.',
          central(10, 18, 10, 22),
        )
        ..say(
          _id,
          alex,
          'Added mine, sorry in advance.',
          central(10, 18, 10, 24),
        );
      await _open(tester, world);
    },
  ),
  BoardShot(
    board: 'V2ChatClearsSoon',
    dark: 'DarkV2ChatClearsSoon',
    open: (tester) async {
      final world = _bonfireChat(
        now: central(11, 13, 10, 5),
        posted: central(11, 13, 10),
        card: ChatPhotoLastCallCard(clearsAt: central(11, 17, 0).toUtc()),
        photos: 24,
      );
      world
        ..say(
          _id,
          sam,
          'Found a blue hoodie by the fence. Anyone?',
          central(10, 20, 18, 12),
        )
        ..say(
          _id,
          morgan,
          'Mine! Grabbing it Friday.',
          central(10, 20, 18, 40),
        );
      await _open(tester, world);
    },
  ),
];
