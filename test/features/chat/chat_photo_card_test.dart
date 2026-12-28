// The two lines Rounds posts in an event's chat about its photos (photos-2,
// Part A), read as cards: what each holds, back through the copy kept on
// the phone, and what the event page's Chat card says of each. A line that
// can't be read is left out, as any other is.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

Map<String, dynamic> _row(Map<String, dynamic> data) => {
  'id': 'm1',
  'event_id': 'e1',
  'author_id': null,
  'kind': 'system',
  'body': '',
  'data': data,
  'created_at': '2026-11-29T16:00:00Z',
};

void main() {
  final lines = <Map<String, dynamic>, ChatPhotoCard>{
    {'line': 'photos_ask', 'night': true}: const ChatPhotoAskCard(night: true),
    {'line': 'photos_ask', 'night': false}: const ChatPhotoAskCard(
      night: false,
    ),
    {'line': 'photos_last_call', 'clears_at': '2026-12-29T06:00:00+00:00'}:
        ChatPhotoLastCallCard(clearsAt: DateTime.utc(2026, 12, 29, 6)),
  };

  for (final MapEntry(key: data, value: card) in lines.entries) {
    test('$data is a card, now and back from the phone\'s copy', () {
      final message = ChatMessage.fromRow(_row(data));
      expect(message.kind, ChatMessageKind.photos);
      expect(message.card, card);
      expect(message.authorId, isNull);
      final back = ChatMessage.fromRow(message.toRow());
      expect(back.kind, ChatMessageKind.photos);
      expect(back.card, card);
      expect(back.room, const ChatRoom.event('e1'));
    });
  }

  test('one whose parts can\'t be read stays a grey line with no words', () {
    for (final data in <Map<String, dynamic>>[
      {'line': 'photos_ask'},
      {'line': 'photos_ask', 'night': 'yes'},
      {'line': 'photos_last_call'},
      {'line': 'photos_last_call', 'clears_at': 'soon'},
      {'line': 'photos_party'},
    ]) {
      final message = ChatMessage.fromRow(_row(data));
      expect(message.kind, ChatMessageKind.system, reason: '$data');
      expect(message.card, isNull, reason: '$data');
    }
  });

  test('the Chat card says what Rounds did', () {
    expect(
      strings.photosAskCardLine(AppConfig.appName),
      'Rounds asked for photos',
    );
    expect(strings.photosAskCardLineClears, 'This chat clears soon');
  });

  testWidgets('a row the server wrote reads the same in the open chat', (
    tester,
  ) async {
    final world = ChatWorld(alex);
    final id = world.friendsgiving();
    world.chat.addMessage(
      ChatMessage.fromRow({
        ..._row({'line': 'photos_ask', 'night': true}),
        'event_id': id,
        'created_at': '2026-11-28T16:00:00Z',
      }),
    );
    await world.open(tester, id);
    expect(inChat(find.text(strings.photosAskTitle)), findsOneWidget);
  });
}
