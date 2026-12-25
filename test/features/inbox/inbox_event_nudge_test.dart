// The bell's event nudge row (nudges-1, `event_nudge`): the host's Nudge
// all, or Rounds by itself. It is read only with what it asks; asking to
// answer, it asks your RSVP and reads as the old nudge to reply; asking to
// pay or bring something it names the host; sent by Rounds it names
// nobody and has the bell. Each opens the event page inside Home.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import 'inbox_test_kit.dart';

Map<String, dynamic> serverRow(Map<String, dynamic> data) => {
  'id': 'n1',
  'kind': 'event_nudge',
  'event_id': 'friendsgiving',
  'actor_id': jordan.id,
  'data': {
    'title': 'Friendsgiving',
    'starts_at': '2026-11-28T23:00:00Z',
    'time_zone': 'America/Chicago',
    'actor_name': 'Jordan',
    ...data,
  },
  'created_at': '2026-11-28T21:00:00+00:00',
};

String sentence(Map<String, dynamic> data) => strings.inboxSentenceText(
  InboxRowReader.read(serverRow(data))!,
  zone,
  twentyFourHour: false,
);

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  test('the kind is "event_nudge", about an event, opening its page in '
      'Home', () {
    expect(PushKind.fromServer('event_nudge'), PushKind.eventNudge);
    expect(PushKind.eventNudge.aboutEvent, isTrue);
    final target = PushTarget.fromData({
      PushTarget.kindKey: 'event_nudge',
      PushTarget.eventIdKey: 'friendsgiving',
    });
    expect(
      target?.location,
      AppRoutes.eventOn(AppRoutes.home, 'friendsgiving'),
    );
  });

  group('what it asks', () {
    test('is read from asks and automatic', () {
      final cases = <(Object?, Object?), InboxNudge?>{
        (['answer'], false): InboxNudge.answer,
        (['answer', 'pay'], false): InboxNudge.answerAndMore,
        (['pay', 'bring'], null): InboxNudge.other,
        (['bring'], false): InboxNudge.other,
        (['answer', 'bring'], true): InboxNudge.autoAnswer,
        (['pay'], true): InboxNudge.autoOther,
        (['answer', 'later'], false): InboxNudge.answer,
        (['later'], false): null,
        (<String>[], false): null,
        ('answer', false): null,
        (null, false): null,
      };
      cases.forEach((given, nudge) {
        expect(
          InboxNudge.fromData(given.$1, given.$2),
          nudge,
          reason: '$given',
        );
      });
    });

    test('asks your RSVP only when it asks you to answer', () {
      InboxAsk? asks(List<String> what, {bool automatic = false}) =>
          InboxRowReader.read(
            serverRow({'asks': what, 'automatic': automatic}),
          )!.asks;
      expect(asks(['answer']), InboxAsk.rsvp);
      expect(asks(['answer', 'pay']), InboxAsk.rsvp);
      expect(asks(['answer'], automatic: true), InboxAsk.rsvp);
      expect(asks(['pay']), isNull);
      expect(asks(['bring'], automatic: true), isNull);
    });

    test('a row asking nothing this build knows is left out', () {
      expect(InboxRowReader.read(serverRow({})), isNull);
      expect(
        InboxRowReader.read(
          serverRow({
            'asks': ['later'],
          }),
        ),
        isNull,
      );
    });

    test('another kind keeps no nudge', () {
      final item = InboxRowReader.read({
        ...serverRow({
          'asks': ['answer'],
        }),
        'kind': 'rsvp_nudge',
      })!;
      expect(item.nudge, isNull);
    });
  });

  test('the words: the old nudge to reply, the host about the event, or '
      'Rounds naming nobody', () {
    expect(
      sentence({
        'asks': ['answer'],
        'automatic': false,
      }),
      'Jordan nudged you to reply to Friendsgiving, Sat, Nov 28.',
    );
    for (final asks in [
      ['answer', 'pay'],
      ['pay'],
      ['bring'],
    ]) {
      expect(
        sentence({'asks': asks, 'automatic': false}),
        'Jordan nudged you about Friendsgiving, Sat, Nov 28.',
        reason: '$asks',
      );
    }
    expect(
      sentence({
        'asks': ['answer', 'pay'],
        'automatic': true,
      }),
      'A reminder about Friendsgiving, Sat, Nov 28.',
    );
  });
}
