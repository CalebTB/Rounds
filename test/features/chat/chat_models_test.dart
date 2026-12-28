// Sprint 9's shared chat contract: reading a message, a grey line and the
// Chat card's summary from rows as the server sends them; the failures
// told apart by SQLSTATE alone; the grey lines' words on this phone; the
// outbox's stored form; and where a chat push opens.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/features/chat/chat_failure.dart';
import 'package:rounds/features/chat/chat_line_words.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_summary.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/fake_time_zone.dart';

/// A row of `event_messages` as PostgREST returns it.
Map<String, dynamic> row({
  String id = 'm1',
  String? userId = 'jordan',
  String kind = 'text',
  String body = 'Pushed it an hour so the turkey is done.',
  Map<String, dynamic> data = const {},
}) => {
  'id': id,
  'event_id': 'e1',
  'user_id': userId,
  'kind': kind,
  'body': body,
  'client_id': 'c1',
  'data': data,
  'created_at': '2026-11-28T00:05:00+00:00',
};

/// A grey line's row for [data], with Jordan as the actor.
ChatMessage line(Map<String, dynamic> data) => ChatMessage.fromRow(
  row(
    userId: null,
    kind: 'system',
    body: '',
    data: {'actor_id': 'jordan', 'actor_name': 'Jordan', ...data},
  ),
);

/// [message]'s grey line as Sam's phone in Central words it.
String said(ChatMessage message, {String viewer = 'sam'}) =>
    strings.chatLineText(
      message.line!,
      FakeTimeZone.central,
      viewerId: viewer,
      twentyFourHour: false,
    );

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  group('a message', () {
    test('a text message reads with its sender, words and exact moment', () {
      final message = ChatMessage.fromRow(row());
      expect(message.kind, ChatMessageKind.text);
      expect(message.authorId, 'jordan');
      expect(message.clientId, 'c1');
      expect(message.sentAt, DateTime.utc(2026, 11, 28, 0, 5));
      expect(message.isSystem, isFalse);
      expect(message.line, isNull);
    });

    test('a grey line reads its change, and an unknown one reads none', () {
      final moved = line({
        'change': 'edited',
        'changed': ['time'],
        'starts_at': '2026-11-27T23:00:00Z',
        'time_zone': 'America/Chicago',
        'place_name': 'Jordan’s place',
        'address': null,
      });
      expect(moved.isSystem, isTrue);
      expect(moved.authorId, isNull);
      expect(
        moved.line,
        ChatLineEdited(
          actorId: 'jordan',
          actorName: 'Jordan',
          time: true,
          place: false,
          start: StartsAt(DateTime.utc(2026, 11, 27, 23)),
          placeName: 'Jordan’s place',
        ),
      );
      expect(
        line({'change': 'picked', 'starts_on': '2026-12-05'}).line,
        const ChatLinePicked(
          actorId: 'jordan',
          actorName: 'Jordan',
          start: StartsOn(CalendarDay(2026, 12, 5)),
        ),
      );
      expect(
        line({'change': 'cancelled'}).line,
        const ChatLineCancelled(actorId: 'jordan', actorName: 'Jordan'),
      );
      expect(line({'change': 'renamed'}).line, isNull);
      expect(line({'change': 'picked'}).line, isNull);
    });
  });

  group('the line 14 days before a lapsed group\'s old messages go '
      '(limits-1)', () {
    final warning = line({
      'line': 'chat_clearing',
      'clears_at': '2027-01-14T09:00:00+00:00',
    });

    test('reads the moment they go, and words it with this phone\'s day', () {
      expect(warning.isSystem, isTrue);
      expect(
        warning.line,
        ChatLineClearing(clearsAt: DateTime.utc(2027, 1, 14, 9)),
      );
      // 3 AM on the 14th in Central.
      expect(
        said(warning),
        'Without Rounds+, messages over a year old are deleted on Thu, '
        'Jan 14.',
      );
      // An hour to midnight on the 13th in Central.
      expect(
        said(
          line({
            'line': 'chat_clearing',
            'clears_at': '2027-01-14T05:00:00+00:00',
          }),
        ),
        'Without Rounds+, messages over a year old are deleted on Wed, '
        'Jan 13.',
      );
    });

    test('goes into the phone\'s copy and reads back the same', () {
      final kept = warning.line!.toData();
      expect(kept['line'], 'chat_clearing');
      expect(ChatLine.fromData(Map<String, dynamic>.of(kept)), warning.line);
    });

    test('one with no moment, or one that can\'t be read, reads as no '
        'line', () {
      expect(line({'line': 'chat_clearing'}).line, isNull);
      expect(line({'line': 'chat_clearing', 'clears_at': 'soon'}).line, isNull);
    });
  });

  test('the Chat card reads its one row, and an empty chat reads none', () {
    final summary = ChatSummary.fromRow({
      'last_message_id': 'm9',
      'last_message_kind': 'text',
      'last_message_user_id': 'priya',
      'last_message_body': 'anyone doing green beans?',
      'last_message_data': <String, dynamic>{},
      'last_message_at': '2026-11-28T18:40:00+00:00',
      'unread_count': 3,
      'chat_muted': true,
      'chat_read_at': '2026-11-28T18:00:00+00:00',
    }, room: ChatRoom.event('e1'));
    expect(summary.last?.id, 'm9');
    expect(summary.last?.room, const ChatRoom.event('e1'));
    expect(summary.last?.body, 'anyone doing green beans?');
    expect(summary.last?.clientId, isNull);
    expect(summary.unreadCount, 3);
    expect(summary.muted, isTrue);
    expect(summary.readAt, DateTime.utc(2026, 11, 28, 18));

    final empty = ChatSummary.fromRow({
      'last_message_id': null,
      'unread_count': 0,
      'chat_muted': false,
      'chat_read_at': null,
    }, room: ChatRoom.event('e1'));
    expect(empty, const ChatSummary.empty());
  });

  test('failures are told apart by SQLSTATE alone', () {
    expect(chatFailureKindForCode('RD001'), ChatFailureKind.notMember);
    expect(chatFailureKindForCode('RD006'), ChatFailureKind.notMember);
    expect(chatFailureKindForCode('42501'), ChatFailureKind.notMember);
    expect(chatFailureKindForCode('RD007'), ChatFailureKind.notFound);
    expect(chatFailureKindForCode('RD027'), ChatFailureKind.notFound);
    expect(chatFailureKindForCode('RD015'), ChatFailureKind.cancelled);
    expect(chatFailureKindForCode('RD028'), ChatFailureKind.notYours);
    expect(chatFailureKindForCode('RD029'), ChatFailureKind.notReportable);
    expect(chatFailureKindForCode('RD030'), ChatFailureKind.refused);
    expect(chatFailureKindForCode('23514'), ChatFailureKind.refused);
    expect(chatFailureKindForCode(null), ChatFailureKind.refused);
  });

  group('grey lines on a phone in Central', () {
    Map<String, dynamic> edited(List<String> changed, {String? place}) => {
      'change': 'edited',
      'changed': changed,
      'starts_at': '2026-11-27T23:00:00Z',
      'place_name': place,
      'address': null,
    };

    test('a moved time says the day and the time, as the bell does', () {
      expect(
        said(line(edited(['time']))),
        'Jordan moved the time to Fri, Nov 27 at 5 PM',
      );
      expect(
        said(line(edited(['time'])), viewer: 'jordan'),
        'You moved the time to Fri, Nov 27 at 5 PM',
      );
    });

    test('a new place names it; a cleared one says it changed', () {
      expect(
        said(line(edited(['place'], place: 'Jordan’s place'))),
        'Jordan moved it to Jordan’s place',
      );
      expect(said(line(edited(['place']))), 'Jordan changed the place');
      expect(
        said(line(edited(['time', 'place'], place: 'Jordan’s place'))),
        'Jordan moved it to Fri, Nov 27 at 5 PM, at Jordan’s place',
      );
      expect(
        said(line(edited(['time', 'place']))),
        'Jordan moved the time to Fri, Nov 27 at 5 PM and changed the place',
      );
    });

    test('a pick and a cancel', () {
      expect(
        said(line({'change': 'picked', 'starts_on': '2026-12-05'})),
        'Jordan picked Sat, Dec 5',
      );
      expect(
        said(line({'change': 'cancelled', 'actor_name': null})),
        'Someone who left cancelled the event',
      );
    });
  });

  test('an outbox entry keeps every field through its stored form', () {
    final entry = ChatOutboxEntry(
      clientId: 'c1',
      room: ChatRoom.event('e1'),
      authorId: 'p1',
      body: 'Waiting',
      createdAt: DateTime.utc(2026, 11, 28, 18),
    );
    expect(ChatOutboxEntry.fromJson(entry.toJson()), entry);
    expect(entry.toJson()['author_id'], 'p1');
    final failed = entry.withFailed(true);
    expect(failed.failed, isTrue);
    expect(ChatOutboxEntry.fromJson(failed.toJson()), failed);
    expect(failed.authorId, 'p1');
  });

  test('an outbox entry stored without who typed it can\'t be read', () {
    final json = ChatOutboxEntry(
      clientId: 'c1',
      room: ChatRoom.event('e1'),
      authorId: 'p1',
      body: 'Waiting',
      createdAt: DateTime.utc(2026, 11, 28, 18),
    ).toJson()..remove('author_id');
    expect(() => ChatOutboxEntry.fromJson(json), throwsA(isA<TypeError>()));
  });

  test('a chat push opens the event\'s chat over Home', () {
    final target = PushTarget.fromData({
      PushTarget.kindKey: 'chat_message',
      PushTarget.eventIdKey: 'e1',
    });
    expect(target?.kind, PushKind.chatMessage);
    expect(target?.location, AppRoutes.chatOn(AppRoutes.home, 'e1'));
    expect(target?.location, '/home/chat/e1');
    expect(target?.opensTab, isFalse);
  });
}
