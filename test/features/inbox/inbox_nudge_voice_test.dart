// plus-2, Builds 5: a nudge sent in Playful or Dry reads in the bell as its
// event's name and then its push's own sentence, word for word as
// V2NudgeVoiceWords writes them (Decided 26). A Standard nudge, one in a
// voice this build doesn't know and one missing what its sentence says read
// exactly as they did.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';
import 'package:rounds/features/nudge_voice/nudge_line.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';

import '../../support/app_harness.dart';
import 'inbox_test_kit.dart';

typedef _Row = ({String kind, Map<String, dynamic> data});

const _game = {
  'title': 'Game night',
  'starts_at': '2027-01-17T01:00:00Z',
  'time_zone': 'America/Chicago',
};

/// In Central, where these tests read it.
const _when = 'Sat, Jan 16 · 7 PM';

_Row _nudge(String kind, Map<String, dynamic> data) =>
    (kind: kind, data: {'actor_name': 'Sam', ...data});

_Row _byHand(List<String> asks, [Map<String, dynamic> data = const {}]) =>
    _nudge('event_nudge', {
      ..._game,
      'asks': asks,
      'automatic': false,
      ...data,
    });

/// Sent by Rounds itself, so it names no one.
_Row _byRounds(List<String> asks, [Map<String, dynamic> data = const {}]) => (
  kind: 'event_nudge',
  data: {..._game, 'asks': asks, 'automatic': true, 'days_to_go': 2, ...data},
);

InboxItem _item(_Row row, {Object? voice}) => InboxRowReader.read({
  'id': 'n1',
  'kind': row.kind,
  'event_id': row.kind == 'balance_nudge' ? null : 'game-night',
  'group_id': 'group-1',
  'actor_id': row.data.containsKey('actor_name') ? sam.id : null,
  'data': {...row.data, 'voice': ?voice},
  'created_at': '2027-01-15T21:00:00+00:00',
})!;

String _reads(_Row row, {Object? voice}) => strings.inboxSentenceText(
  _item(row, voice: voice),
  zone,
  twentyFourHour: false,
);

/// Every nudge that can be sent: its bell row, and its push's sentence in
/// Playful and in Dry, as `send-push`'s own `voice_test.ts` has them.
final Map<NudgeLine, (_Row, String, String)> _every = {
  NudgeLine.reply: (
    _nudge('rsvp_nudge', _game),
    'Sam is looking at your empty chair. $_when.',
    'Sam is still waiting on your answer. $_when.',
  ),
  NudgeLine.vote: (
    _nudge('poll_nudge', {'title': 'Game night'}),
    'Sam can’t pick a day without you. Which ones work?',
    'Sam has a poll. You have a calendar.',
  ),
  NudgeLine.santa: (
    _nudge('santa_nudge', _game),
    'Sam is passing the Secret Santa hat. Are you in?',
    'Secret Santa needs a yes or a no. Sam would take either.',
  ),
  NudgeLine.balance: (
    _nudge('balance_nudge', {'amount_cents': 1250}),
    r'You owe Sam $12.50. Make their day?',
    r'You owe Sam $12.50. Sam remembers.',
  ),
  NudgeLine.answer: (
    _byHand(['answer']),
    'Sam is saving you a spot. Are you in?',
    'Sam needs a number. Are you one of them?',
  ),
  NudgeLine.payNote: (
    _byHand(['pay'], {'note': 'the groceries'}),
    'Sam’s wallet says hi, about the groceries. Your share is in Rounds.',
    'There’s still the matter of the groceries. Your share is in Rounds.',
  ),
  NudgeLine.pay: (
    _byHand(['pay']),
    'Sam’s wallet says hi. Your share is in Rounds.',
    'Your share hasn’t paid itself. It’s in Rounds.',
  ),
  NudgeLine.answerAndPay: (
    _byHand(['answer', 'pay']),
    'Sam has two questions: are you in, and is your share?',
    'Sam needs an answer and your share. In that order.',
  ),
  NudgeLine.payAndBring: (
    _byHand(
      ['pay', 'bring'],
      {
        'labels': ['Ice'],
        'open_count': 1,
      },
    ),
    'Sam is rounding up shares and the bring list. Take a look?',
    'Your share and the bring list both remember you.',
  ),
  NudgeLine.bringOne: (
    _byHand(
      ['bring'],
      {
        'labels': ['Ice'],
        'open_count': 1,
      },
    ),
    'Ice is looking for a ride. Can you bring it?',
    'Ice: still nobody. Can you bring it?',
  ),
  NudgeLine.bringTwo: (
    _byRounds(
      ['bring'],
      {
        'labels': ['Ice', 'Chips'],
        'open_count': 2,
      },
    ),
    'Ice and Chips are looking for a ride. Can you bring one?',
    'Ice and Chips: still nobody. Can you bring one?',
  ),
  NudgeLine.bringMore: (
    _byHand(
      ['bring'],
      {
        'labels': ['Ice', 'Chips'],
        'open_count': 4,
      },
    ),
    'Ice, Chips and more are looking for a ride. Can you bring one?',
    'Ice, Chips and more: still nobody. Can you bring one?',
  ),
  NudgeLine.autoAnswer: (
    _byRounds(['answer']),
    'There’s a you-shaped gap on the list. Are you going?',
    'Yes or no. Both are answers. Are you going?',
  ),
  NudgeLine.autoPay: (
    _byRounds(['pay']),
    'Your share is feeling left out. It’s in Rounds.',
    'Your share is still open. So is Rounds.',
  ),
  NudgeLine.autoAnswerAndPay: (
    _byRounds(['answer', 'pay']),
    'Two little things: are you going, and your share is still open.',
    'No answer, open share. Are you going?',
  ),
  NudgeLine.autoPayAndBring: (
    _byRounds(
      ['pay', 'bring'],
      {
        'labels': ['Ice'],
        'open_count': 1,
      },
    ),
    'Your share and the bring list are asking about you. Go say hi.',
    'Your share and the bring list are waiting. Quietly.',
  ),
};

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  test('every nudge there is has its row here', () {
    expect(_every.keys.toSet(), NudgeLine.values.toSet());
  });

  for (final MapEntry(key: line, value: (row, playful, dry))
      in _every.entries) {
    // A balance nudge is about no event, so it is its sentence alone.
    final title = line == NudgeLine.balance ? '' : 'Game night · ';

    test('${line.name}: Playful and Dry say its event and its push\'s '
        'sentence', () {
      expect(_reads(row, voice: 'playful'), '$title$playful');
      expect(_reads(row, voice: 'dry'), '$title$dry');
      expect(_item(row, voice: 'dry').voiced?.line, line);
    });

    test('${line.name}: Standard, and a voice this build doesn\'t know, '
        'read as they always did', () {
      final today = _reads(row);
      expect(today, isNot(contains('·')));
      expect(_item(row).voiced, isNull);
      for (final voice in <Object>['standard', 'pirate', 'Playful', '', 1]) {
        expect(_reads(row, voice: voice), today, reason: '$voice');
      }
    });
  }

  test('Standard still says what it said before voices', () {
    expect(
      _reads(_byHand(['answer'])),
      'Sam nudged you to reply to Game night, Sat, Jan 16.',
    );
    expect(
      _reads(_nudge('balance_nudge', {'amount_cents': 1250})),
      r'Sam nudged you about $12.50.',
    );
  });

  test('the host\'s name is the bold part, once', () {
    InboxSentence dry(_Row row) => strings.inboxSentence(
      _item(row, voice: 'dry'),
      zone,
      twentyFourHour: false,
    );
    expect(dry(_byHand(['answer'])), (
      before: 'Game night · ',
      name: 'Sam',
      after: ' needs a number. Are you one of them?',
    ));
    expect(dry(_nudge('balance_nudge', {'amount_cents': 1250})), (
      before: 'You owe ',
      name: 'Sam',
      after: r' $12.50. Sam remembers.',
    ));
    // No one is named: nothing is bold.
    expect(dry(_byHand(['pay'])).name, isNull);
  });

  test('a host whose name is gone is Someone, both times', () {
    final item = _item((
      kind: 'balance_nudge',
      data: {'amount_cents': 1250},
    ), voice: 'dry');
    expect(
      strings.inboxSentenceText(item, zone, twentyFourHour: false),
      r'You owe Someone $12.50. Someone remembers.',
    );
  });

  test('a time in it follows the phone\'s clock', () {
    expect(
      strings.inboxSentenceText(
        _item(_nudge('rsvp_nudge', _game), voice: 'dry'),
        zone,
        twentyFourHour: true,
      ),
      contains('19:00'),
    );
  });

  test('one missing what its sentence says reads as Standard', () {
    final short = <_Row>[
      _byHand(['bring']),
      _byHand(['bring'], {'labels': <String>[], 'open_count': 1}),
      _byHand(
        ['bring'],
        {
          'labels': ['Ice'],
          'open_count': 2,
        },
      ),
      _byHand(
        ['bring'],
        {
          'labels': [' '],
          'open_count': 1,
        },
      ),
      _byHand(['answer', 'bring']),
      _byHand(['pay', 'later']),
    ];
    for (final row in short) {
      expect(_item(row, voice: 'dry').voiced, isNull, reason: '${row.data}');
      expect(_reads(row, voice: 'dry'), _reads(row));
    }
  });

  test('only a nudge has a voice', () {
    final row = _nudge('event_new', _game);
    expect(_reads(row, voice: 'playful'), _reads(row));
  });

  test('its voice makes no other difference: it asks the same', () {
    final row = _byHand(['answer']);
    expect(_item(row, voice: 'playful').asks, InboxAsk.rsvp);
    expect(_item(row, voice: 'playful'), isNot(_item(row)));
    expect(
      _item(row, voice: 'playful'),
      _item(row, voice: NudgeVoice.playful.serverName),
    );
  });
}
