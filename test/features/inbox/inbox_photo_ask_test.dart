// The ask for photos in the bell's list (photos-2, Part A): read with its
// event and when it was, nobody behind it, the camera for its picture; it
// only tells, and it opens the event's chat over Home, as its push does.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/chat_on_screen.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_picture.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import 'inbox_test_kit.dart';

InboxItem _ask({bool night = true}) => InboxItem(
  id: 'ask',
  kind: PushKind.photoAsk,
  eventId: 'friendsgiving',
  title: 'Friendsgiving',
  night: night,
  createdAt: fivePmInCentral.subtract(const Duration(hours: 1)),
);

Map<String, dynamic> _row(Map<String, dynamic> data) => {
  'id': 'n1',
  'kind': 'photo_ask',
  'event_id': 'friendsgiving',
  'actor_id': null,
  'data': data,
  'created_at': '2026-11-28T15:00:00Z',
};

void main() {
  test('the kind is about its event, and only tells', () {
    expect(PushKind.fromServer('photo_ask'), PushKind.photoAsk);
    expect(PushKind.photoAsk.aboutEvent, isTrue);
    expect(PushKind.photoAsk.needsYou, isFalse);
  });

  test('its push opens the event\'s chat over Home, and shows no banner '
      'over that chat', () {
    final target = PushTarget.fromData({
      PushTarget.kindKey: 'photo_ask',
      PushTarget.eventIdKey: 'friendsgiving',
    })!;
    expect(target.location, AppRoutes.chatOn(AppRoutes.home, 'friendsgiving'));
    expect(target.opensTab, isFalse);
    final screen = ChatOnScreen()..shows('friendsgiving');
    expect(screen.shown(target), isTrue);
    screen.shows('another');
    expect(screen.shown(target), isFalse);
    expect(PushTarget.fromData({PushTarget.kindKey: 'photo_ask'}), isNull);
  });

  test('it is read with its event and whether that was at night', () {
    final item = InboxRowReader.read(
      _row({'title': 'Friendsgiving', 'night': true}),
    )!;
    expect(item.kind, PushKind.photoAsk);
    expect(item.night, isTrue);
    expect(item.actorId, isNull);
    expect(
      InboxRowReader.read(_row({'title': 'Friendsgiving'}))!.night,
      isFalse,
    );
  });

  test('it says when the event was', () {
    String say(InboxItem item) =>
        strings.inboxSentenceText(item, zone, twentyFourHour: false);
    expect(
      say(_ask()),
      'Got photos from Friendsgiving last night? Add them for everyone.',
    );
    expect(
      say(_ask(night: false)),
      'Got photos from Friendsgiving yesterday? Add them for everyone.',
    );
  });

  testWidgets('its row has the camera, and a tap opens the chat', (
    tester,
  ) async {
    final world = InboxWorld();
    world.inbox.items.add(_ask());
    await world.pump(tester);
    await tester.tap(bell);
    await tester.pumpAndSettle();

    final icon = tester.widget<AppRowIcon>(
      find.descendant(
        of: find.byType(InboxPicture),
        matching: find.byType(AppRowIcon),
      ),
    );
    expect(icon.icon, AppIcons.camera);

    await tester.tap(find.textContaining('Got photos from'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).room.eventId,
      'friendsgiving',
    );
  });
}
