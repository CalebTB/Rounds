// The cards Rounds posts in an event's chat about its photos (photos-2,
// Part A): the ask (V2ChatPhotoAsk), the count it becomes (V2ChatPhotoCount)
// and the last call (V2ChatClearsSoon), what each says and where each goes.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_hold_menu.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/photos/ask/photo_ask_frame.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photo_providers.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/event/event_photos_page.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_event_photo_store.dart';
import '../../../support/fake_photos.dart';
import 'photo_ask_kit.dart';

final _lapsed = PhotosPass(
  PhotosPassState.lapsed,
  endedAt: DateTime.utc(2026, 11, 28, 12),
);

void main() {
  testWidgets('with no photos yet it asks, and says where they go', (
    tester,
  ) async {
    await askWorld().open(tester, askId);

    expect(onCard(find.text(strings.photosAskTitle)), findsOneWidget);
    expect(onCard(find.text(strings.photosAskBody)), findsOneWidget);
    expect(onCard(find.textContaining('10 AM')), findsOneWidget);
    expect(addPhotos, findsOneWidget);
    expect(seeAll, findsNothing);
    expect(cardTiles, findsNothing);
  });

  testWidgets('an afternoon\'s event was yesterday, not last night', (
    tester,
  ) async {
    final world = askWorld(card: const ChatPhotoAskCard(night: false));
    await world.open(tester, askId);
    expect(onCard(find.text(strings.photosAskTitleDay)), findsOneWidget);

    world.nowHas(askPhotos(1, [riley]));
    await tester.pumpAndSettle();
    expect(onCard(find.text(strings.photosAskCountTitleDay)), findsOneWidget);
  });

  testWidgets('Add photos puts them on the event, and nothing in the chat', (
    tester,
  ) async {
    final world = askWorld()
      ..picker = (FakePhotoPicker()..several = [testPhotoBytes]);
    await world.open(tester, askId);
    await tester.tap(addPhotos);
    await tester.pumpAndSettle();
    expect(
      find.text(strings.photosEventSheetLine('Friendsgiving')),
      findsOneWidget,
    );
    await tester.tap(find.text(strings.photosEventChoose));
    await tester.pumpAndSettle();

    final store =
        ProviderScope.containerOf(
              tester.element(find.byType(ChatScreen)),
            ).read(eventPhotoStoreProvider)
            as FakeEventPhotoStore;
    expect(store.steps, contains('finish client-b'));
    expect(world.chat.sends, isEmpty);
  });

  testWidgets('once there are photos the same card counts them, newest four '
      'first, and nothing is added to the chat', (tester) async {
    final world = askWorld();
    await world.open(tester, askId);
    world.nowHas(askPhotos(6, [riley, alex]));
    await tester.pumpAndSettle();

    expect(askCard, findsOneWidget);
    expect(onCard(find.text(strings.photosAskTitle)), findsNothing);
    expect(onCard(find.text(strings.photosAskCountTitle)), findsOneWidget);
    expect(onCard(find.textContaining('6 photos')), findsOneWidget);
    expect(cardTiles, findsNWidgets(4));
    expect(addPhotos, findsOneWidget);
    expect(seeAll, findsOneWidget);
  });

  for (final (name, way) in [
    ('See all', () => seeAll),
    ('a photo', () => cardTiles.first),
  ]) {
    testWidgets('$name opens the event\'s photos', (tester) async {
      await askWorld(photos: askPhotos(2, [riley])).open(tester, askId);
      await tester.tap(way());
      await tester.pumpAndSettle();
      expect(find.byType(EventPhotosPage), findsOneWidget);
      expect(find.byType(ChatScreen), findsNothing);
    });
  }

  testWidgets('three days before the end it says the last day, and how many '
      'photos stay', (tester) async {
    final world = askWorld(
      card: clearsSoon,
      photos: askPhotos(41, [riley, alex]),
    );
    await world.open(tester, askId);

    expect(onCard(find.text('This chat clears on Nov 30')), findsOneWidget);
    expect(
      onCard(find.text(strings.photosAskClearsStayAdd(41))),
      findsOneWidget,
    );
    expect(cardTiles, findsNothing);
    expect(addPhotos, findsOneWidget);
    expect(seeAll, findsOneWidget);
  });

  testWidgets('with no photos at the end it asks for the last ones', (
    tester,
  ) async {
    await askWorld(card: clearsSoon).open(tester, askId);
    expect(onCard(find.text(strings.photosAskClearsAdd)), findsOneWidget);
    expect(addPhotos, findsOneWidget);
    expect(seeAll, findsNothing);
  });

  for (final (name, card, says) in [
    ('the count', lastNight, strings.photosAskCountTitle),
    ('the last call', clearsSoon, strings.photosAskClearsStay(3)),
  ]) {
    testWidgets('once Rounds+ has ended $name shows what is there, asks for '
        'no more, and doesn\'t say why', (tester) async {
      final world = askWorld(card: card, photos: askPhotos(3, [riley]));
      world.eventPhotos.passes = {world.groupId: _lapsed};
      await world.open(tester, askId);
      expect(onCard(find.text(says)), findsOneWidget);
      expect(addPhotos, findsNothing);
      expect(seeAll, findsOneWidget);
      expect(find.textContaining('Rounds+'), findsNothing);
    });
  }

  testWidgets('an ask nobody can answer is not there', (tester) async {
    final world = askWorld();
    world.eventPhotos.passes = {world.groupId: _lapsed};
    await world.open(tester, askId);
    expect(find.text(strings.photosAskTitle), findsNothing);
    expect(addPhotos, findsNothing);
    expect(tester.takeException(), isNull);
  });

  // Alex's own group has Rounds+; the event is another group's.
  for (final (name, card, frames) in [
    ('isn\'t asked for photos they can\'t add', lastNight, 0),
    ('still hears when the chat clears', clearsSoon, 1),
  ]) {
    testWidgets('a guest from outside the group $name', (tester) async {
      final world = askWorld(card: card, groupId: 'another-group');
      await world.open(tester, askId);
      expect(tester.takeException(), isNull);
      expect(onCard(find.byType(PhotoAskFrame)), findsNWidgets(frames));
      expect(addPhotos, findsNothing);
      expect(seeAll, findsNothing);
    });
  }

  testWidgets('photos that can\'t be read leave the ask as it was posted', (
    tester,
  ) async {
    final world = askWorld()
      ..eventPhotos.failure = EventPhotoFailureKind.offline;
    await world.open(tester, askId);
    expect(onCard(find.text(strings.photosAskTitle)), findsOneWidget);
    expect(addPhotos, findsOneWidget);
  });

  testWidgets('it is nobody\'s message: holding it opens no menu', (
    tester,
  ) async {
    await askWorld().open(tester, askId);
    await tester.longPress(onCard(find.text(strings.photosAskBody)));
    await tester.pumpAndSettle();
    expect(find.byType(ChatHoldMenu), findsNothing);
  });
}
