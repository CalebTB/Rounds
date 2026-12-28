// What the tests of the event chat's photo cards share (photos-2, Part A):
// Friendsgiving, last night in The Usuals, which has Rounds+, with the
// card Rounds posted in its chat this morning, Alex on this phone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/ask/event_photo_ask_card.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/shared/photo_tile.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../chat/chat_test_kit.dart';

export '../../../support/fake_event_photos.dart';
export '../../chat/chat_test_kit.dart';

const askId = 'friendsgiving';

const lastNight = ChatPhotoAskCard(night: true);

/// The chat clears as Tue, Dec 1 starts in Central, so Mon, Nov 30 is its
/// last day.
final clearsSoon = ChatPhotoLastCallCard(clearsAt: central(12, 1, 0).toUtc());

/// Alex's phone, with [card] posted at 10 this morning and [photos] on the
/// event, newest first. With [groupId] the event is that group's, and Alex
/// a guest on it.
ChatWorld askWorld({
  ChatPhotoCard card = lastNight,
  List<EventPhoto> photos = const [],
  bool cancelled = false,
  String? groupId,
}) {
  final world = ChatWorld(alex);
  world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
  world.events.addEvent(
    id: askId,
    groupId: groupId ?? world.groupId,
    creatorId: jordan.id,
    title: 'Friendsgiving',
    start: StartsAt(central(11, 27, 19)),
    cancelled: cancelled,
    dayZone: zone,
  );
  if (groupId != null) world.events.oneOffGuests[askId] = {alex.id};
  world.eventPhotos.byEvent = {askId: photos};
  world.chat.addMessage(
    ChatMessage(
      id: 'photos',
      room: const ChatRoom.event(askId),
      kind: ChatMessageKind.photos,
      body: '',
      sentAt: central(11, 28, 10).toUtc(),
      card: card,
    ),
  );
  return world;
}

/// [count] photos, newest first, `p1` on, from [by] in turn.
List<EventPhoto> askPhotos(int count, List<TestPerson> by) => [
  for (var i = 0; i < count; i++)
    photoOf(
      'p${i + 1}',
      eventId: askId,
      userId: by[i % by.length].id,
      minutesAgo: i,
    ),
];

extension AskWorld on ChatWorld {
  /// [photos] are on the event now, and every phone hears it.
  void nowHas(List<EventPhoto> photos) {
    eventPhotos
      ..byEvent = {askId: photos}
      ..heard(askId);
  }
}

Finder get askCard => find.byType(EventPhotoAskCard);

/// [finder] on the card.
Finder onCard(Finder finder) => find.descendant(of: askCard, matching: finder);

Finder cardButton(String label) => onCard(
  find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == label,
  ),
);

Finder get addPhotos => cardButton(strings.photosEventAddPhotos);
Finder get seeAll => cardButton(strings.photosAskSeeAll);
Finder get cardTiles => onCard(find.byType(PhotoTile));
