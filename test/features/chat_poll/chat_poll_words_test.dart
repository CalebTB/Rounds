// How a poll is worded outside its card (Chat piece 2, Part E): the event
// page's Chat card and the crew chat card read "Priya started a poll"
// when it is the last message, and a reply's quote of it reads "Poll".
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_card_words.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_quote.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/fake_time_zone.dart';

void main() {
  final pollLine = ChatMessage.fromRow({
    'id': 'm1',
    'event_id': 'e1',
    'user_id': null,
    'kind': 'system',
    'body': '',
    'data': {'line': 'poll', 'poll_id': 'p1', 'actor_id': 'priya'},
    'created_at': '2026-11-28T18:50:00+00:00',
  });

  String? lastLine(String viewerId) => strings.chatCardLine(
    pollLine,
    viewerId: viewerId,
    nameOf: (id) => id == 'priya' ? 'Priya' : null,
    zone: FakeTimeZone.central,
    twentyFourHour: false,
  );

  test('the Chat card\'s last line says who started a poll', () {
    expect(lastLine('sam'), 'Priya started a poll');
    expect(lastLine('priya'), 'You started a poll');
  });

  test('a reply\'s quote of a poll reads "Poll"', () {
    expect(ChatQuoteShown(pollLine).lineIn(strings), 'Poll');
  });
}
