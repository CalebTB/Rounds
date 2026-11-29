// The Secret Santa repository's requests, against a stand-in for
// Supabase's REST API: what it reads in one request and what it reads
// beside it, how it builds the Secret Santa a person sees (their answer,
// who's in, who hasn't answered, the host's pairs, their wish list, and
// after the draw their match and the match's list), the upserts and server
// functions' arguments, and how each server error code becomes a problem
// the screen can word, the same in every method.
//
// The stand-in answers as PostgREST does (see the events repository's
// test): an error is its HTTP status with `{code, message, details,
// hint}`, where code is the SQLSTATE.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/data/supabase_santa_repository.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_match.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';

import '../../support/fake_postgrest.dart';

const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';
const alex = '00000000-0000-4000-8000-000000000003';
const riley = '00000000-0000-4000-8000-000000000004';
const casey = '00000000-0000-4000-8000-000000000005';
const usuals = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';
const swap = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';

Matcher failsWith(SantaProblem problem) =>
    throwsA(isA<SantaFailure>().having((f) => f.problem, 'problem', problem));

/// The swap as a person reads it: Sam hosts, with what the access rules
/// let that person see in [santa], or Secret Santa off for null.
Map<String, Object?> swapRow({Object? santa}) => {
  'id': swap,
  'group_id': usuals,
  'creator_id': sam,
  'secret_santa': santa,
};

Map<String, Object?> santaRow({
  int? budgetCents = 2500,
  String? drawnAt,
  List<Object?> participants = const [],
  List<Object?> exclusions = const [],
  List<Object?> assignments = const [],
  List<Object?> wishes = const [],
}) => {
  'budget_cents': budgetCents,
  'drawn_at': drawnAt,
  'ss_participants': participants,
  'ss_exclusions': exclusions,
  'ss_assignments': assignments,
  'ss_wishes': wishes,
};

Map<String, Object?> answerRow(String who, bool joined, String at) => {
  'user_id': who,
  'joined': joined,
  'answered_at': at,
};

/// Before the draw: Riley in first, then Jordan not this year, then Sam in.
/// Casey answered too, then left the group.
final answers = [
  answerRow(sam, true, '2026-11-29T19:00:00+00:00'),
  answerRow(jordan, false, '2026-11-29T18:30:00+00:00'),
  answerRow(riley, true, '2026-11-29T18:00:00+00:00'),
  answerRow(casey, true, '2026-11-29T17:00:00+00:00'),
];

/// The active members, in the order they joined: Casey has left.
final members = [
  {'user_id': sam},
  {'user_id': jordan},
  {'user_id': alex},
  {'user_id': riley},
];

/// Answers each request by its table: the event, the members, a profile.
Answer Function(SeenRequest) byTarget({
  required Object? event,
  Object? profiles = const <Object?>[],
}) =>
    (request) => switch (request.target) {
      'events' => (status: 200, body: [event]),
      'memberships' => (status: 200, body: members),
      'profiles' => (status: 200, body: profiles),
      _ => (status: 404, body: null),
    };

void main() {
  late FakePostgrest server;
  late SupabaseSantaRepository santa;

  setUp(() async {
    server = await FakePostgrest.start();
    santa = SupabaseSantaRepository(server.client);
  });
  tearDown(() => server.stop());

  SeenRequest seenAt(String target) =>
      server.seen.singleWhere((request) => request.target == target);

  group('load', () {
    test('reads the event with its Secret Santa and the four tables in one '
        'request, naming every column, as a list of at most one', () async {
      server.answer = byTarget(event: swapRow(santa: santaRow()));
      await santa.load(swap, personId: jordan);

      final request = seenAt('events');
      expect(request.method, 'GET');
      expect(
        request.query['select'],
        'id,group_id,creator_id,'
        'secret_santa(budget_cents,drawn_at,'
        'ss_participants(user_id,joined,answered_at),'
        'ss_exclusions(a,b),'
        'ss_assignments(giver,receiver),'
        'ss_wishes(user_id,note,links))',
      );
      expect(request.query['select'], isNot(contains('*')));
      expect(request.query['id'], 'eq.$swap');
      expect(request.query['limit'], '1');
    });

    test(
      'reads the group\'s active members in the order they joined',
      () async {
        server.answer = byTarget(event: swapRow(santa: santaRow()));
        final detail = await santa.load(swap, personId: jordan);

        final request = seenAt('memberships');
        expect(request.query['select'], 'user_id');
        expect(request.query['group_id'], 'eq.$usuals');
        expect(request.query['left_at'], 'is.null');
        expect(
          request.query['order'],
          'joined_at.asc.nullslast,user_id.asc.nullslast',
        );
        expect(detail.members, [sam, jordan, alex, riley]);
      },
    );

    test('before the draw: the gift limit, each active member\'s answer in '
        'the order given, and who hasn\'t answered', () async {
      server.answer = byTarget(
        event: swapRow(santa: santaRow(participants: answers)),
      );
      final detail = await santa.load(swap, personId: jordan);

      expect(detail.eventId, swap);
      expect(detail.groupId, usuals);
      expect(detail.hostId, sam);
      expect(detail.personId, jordan);
      expect(detail.isHost, isFalse);
      expect(detail.budgetCents, 2500);
      expect(detail.budgetDollars, 25);
      expect(detail.isDrawn, isFalse);
      expect(detail.drawnAt, isNull);
      // Casey left: the draw leaves her out, and so does who's in.
      expect(detail.answers.keys, [riley, jordan, sam]);
      expect(detail.myAnswer, SantaAnswer.notThisYear);
      expect(detail.joinedIds, [riley, sam]);
      expect(detail.notThisYearIds, [jordan]);
      expect(detail.unansweredIds, [alex]);
      expect(detail.pairs, isEmpty);
      expect(detail.myWish, WishList.empty);
      expect(detail.match, isNull);
      // No match, so no profile is asked for.
      expect(server.seen.where((r) => r.target == 'profiles'), isEmpty);
    });

    test('no gift limit, and no answer yet', () async {
      server.answer = byTarget(
        event: swapRow(santa: santaRow(budgetCents: null)),
      );
      final detail = await santa.load(swap, personId: alex);
      expect(detail.budgetCents, isNull);
      expect(detail.budgetDollars, isNull);
      expect(detail.myAnswer, isNull);
      expect(detail.unansweredIds, [sam, jordan, alex, riley]);
    });

    test('the host reads the pairs, either order the same pair', () async {
      server.answer = byTarget(
        event: swapRow(
          santa: santaRow(
            exclusions: [
              {'a': sam, 'b': jordan},
              {'a': alex, 'b': riley},
            ],
          ),
        ),
      );
      final detail = await santa.load(swap, personId: sam);
      expect(detail.isHost, isTrue);
      expect(detail.pairs, [
        const SantaPair(jordan, sam),
        const SantaPair(alex, riley),
      ]);
    });

    test('the caller\'s own wish list: its note and links, a link\'s name '
        'or none', () async {
      server.answer = byTarget(
        event: swapRow(
          santa: santaRow(
            wishes: [
              {
                'user_id': jordan,
                'note': 'Cozy things',
                'links': [
                  {'url': 'https://example.com/socks', 'name': 'Socks'},
                  {'url': 'https://example.com/mug'},
                  {'url': 'https://example.com/tea', 'name': null},
                ],
              },
            ],
          ),
        ),
      );
      final detail = await santa.load(swap, personId: jordan);
      expect(
        detail.myWish,
        const WishList(
          note: 'Cozy things',
          links: [
            WishLink(url: 'https://example.com/socks', name: 'Socks'),
            WishLink(url: 'https://example.com/mug'),
            WishLink(url: 'https://example.com/tea'),
          ],
        ),
      );
    });

    test('after the draw: the caller\'s match, their first name and their '
        'wish list', () async {
      server.answer = byTarget(
        event: swapRow(
          santa: santaRow(
            drawnAt: '2026-12-10T20:00:00+00:00',
            participants: answers,
            assignments: [
              {'giver': jordan, 'receiver': riley},
            ],
            wishes: [
              {'user_id': jordan, 'note': null, 'links': <Object?>[]},
              {
                'user_id': riley,
                'note': 'Books',
                'links': [
                  {'url': 'https://example.com/b', 'name': 'A book'},
                ],
              },
            ],
          ),
        ),
        profiles: [
          {'display_name': 'Riley'},
        ],
      );
      final detail = await santa.load(swap, personId: jordan);

      expect(detail.isDrawn, isTrue);
      expect(detail.drawnAt, DateTime.utc(2026, 12, 10, 20));
      expect(detail.myWish, WishList.empty);
      expect(
        detail.match,
        const SantaMatch(
          receiverId: riley,
          name: 'Riley',
          wish: WishList(
            note: 'Books',
            links: [WishLink(url: 'https://example.com/b', name: 'A book')],
          ),
        ),
      );
      final profile = seenAt('profiles');
      expect(profile.query['select'], 'display_name');
      expect(profile.query['id'], 'eq.$riley');
      expect(profile.query['limit'], '1');
    });

    test('a match who left the group, whose profile can\'t be read, is a '
        'match with no name, with no wish list written', () async {
      server.answer = byTarget(
        event: swapRow(
          santa: santaRow(
            drawnAt: '2026-12-10T20:00:00+00:00',
            assignments: [
              {'giver': jordan, 'receiver': casey},
            ],
          ),
        ),
      );
      final detail = await santa.load(swap, personId: jordan);
      expect(
        detail.match,
        const SantaMatch(receiverId: casey, name: null, wish: WishList.empty),
      );
    });

    test('someone who wasn\'t in the draw has no match', () async {
      server.answer = byTarget(
        event: swapRow(santa: santaRow(drawnAt: '2026-12-10T20:00:00+00:00')),
      );
      final detail = await santa.load(swap, personId: alex);
      expect(detail.isDrawn, isTrue);
      expect(detail.match, isNull);
    });

    test('a Secret Santa row embedded as a list reads the same', () async {
      server.answer = byTarget(event: swapRow(santa: [santaRow()]));
      final detail = await santa.load(swap, personId: jordan);
      expect(detail.budgetDollars, 25);
    });

    test('an event with Secret Santa off is off', () async {
      server.answer = byTarget(event: swapRow());
      await expectLater(
        santa.load(swap, personId: jordan),
        failsWith(SantaProblem.off),
      );
      server.answer = byTarget(event: swapRow(santa: <Object?>[]));
      await expectLater(
        santa.load(swap, personId: jordan),
        failsWith(SantaProblem.off),
      );
    });

    test('an event the caller can\'t see is notFound', () async {
      // Row-level security hides it from anyone outside its group.
      server.answer = (_) => (status: 200, body: <Object?>[]);
      await expectLater(
        santa.load(swap, personId: alex),
        failsWith(SantaProblem.notFound),
      );
    });

    test('an error keeps its own code, not its HTTP status', () async {
      server.answer = (_) => postgrestError('42501', status: 401);
      await expectLater(
        santa.load(swap, personId: jordan),
        failsWith(SantaProblem.refused),
      );
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        santa.load(swap, personId: jordan),
        failsWith(SantaProblem.unreachable),
      );
    });
  });

  group('answer', () {
    test('upserts the caller\'s own row, by event and person', () async {
      await santa.answer(swap, personId: jordan, answer: SantaAnswer.joined);
      await santa.answer(
        swap,
        personId: jordan,
        answer: SantaAnswer.notThisYear,
      );

      final [first, second] = server.seen;
      expect(first.method, 'POST');
      expect(first.target, 'ss_participants');
      expect(first.query['on_conflict'], 'event_id,user_id');
      expect(first.header('prefer'), contains('resolution=merge-duplicates'));
      expect(first.body, {'event_id': swap, 'user_id': jordan, 'joined': true});
      expect(second.body, {
        'event_id': swap,
        'user_id': jordan,
        'joined': false,
      });
    });

    test('after the draw it is refused as drawn', () async {
      server.answer = (_) => postgrestError('RD009');
      await expectLater(
        santa.answer(swap, personId: jordan, answer: SantaAnswer.joined),
        failsWith(SantaProblem.alreadyDrawn),
      );
    });
  });

  group('saveWish', () {
    test('upserts the caller\'s list whole: the note trimmed, each link '
        'with its name, or without one', () async {
      await santa.saveWish(
        swap,
        personId: jordan,
        wish: const WishList(
          note: '  Cozy things \n',
          links: [
            WishLink(url: 'https://example.com/socks', name: ' Socks '),
            WishLink(url: 'https://example.com/mug'),
            WishLink(url: 'https://example.com/tea', name: '  '),
          ],
        ),
      );

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'ss_wishes');
      expect(request.query['on_conflict'], 'event_id,user_id');
      expect(request.body, {
        'event_id': swap,
        'user_id': jordan,
        'note': 'Cozy things',
        'links': [
          {'url': 'https://example.com/socks', 'name': 'Socks'},
          {'url': 'https://example.com/mug'},
          {'url': 'https://example.com/tea'},
        ],
      });
    });

    test('an empty list clears the note and the links', () async {
      await santa.saveWish(
        swap,
        personId: jordan,
        wish: const WishList(note: '  '),
      );
      expect(server.seen.single.body, {
        'event_id': swap,
        'user_id': jordan,
        'note': null,
        'links': <Object?>[],
      });
    });

    test('a field the server refuses is badField', () async {
      server.answer = (_) => postgrestError('23514');
      await expectLater(
        santa.saveWish(swap, personId: jordan, wish: WishList.empty),
        failsWith(SantaProblem.badField),
      );
    });
  });

  group('the host\'s setup and the draw', () {
    test('the gift limit is sent in cents, and null clears it', () async {
      server.answer = (_) => (status: 204, body: null);
      await santa.setGiftLimit(swap, dollars: 25);
      await santa.setGiftLimit(swap, dollars: null);

      final [set, cleared] = server.seen;
      expect(set.method, 'POST');
      expect(set.target, 'rpc/set_secret_santa_budget');
      expect(set.body, {'target_event_id': swap, 'new_budget_cents': 2500});
      expect(cleared.body, {'target_event_id': swap, 'new_budget_cents': null});
    });

    test('a pair is added and removed through its server function', () async {
      server.answer = (_) => (status: 204, body: null);
      await santa.addPair(swap, const SantaPair(sam, jordan));
      await santa.removePair(swap, const SantaPair(alex, riley));

      final [added, removed] = server.seen;
      expect(added.target, 'rpc/add_ss_exclusion');
      expect(added.body, {
        'target_event_id': swap,
        'person_a': sam,
        'person_b': jordan,
      });
      expect(removed.target, 'rpc/remove_ss_exclusion');
      expect(removed.body, {
        'target_event_id': swap,
        'person_a': alex,
        'person_b': riley,
      });
    });

    test('the draw calls draw_secret_santa', () async {
      server.answer = (_) => (status: 204, body: null);
      await santa.draw(swap);
      final request = server.seen.single;
      expect(request.target, 'rpc/draw_secret_santa');
      expect(request.body, {'target_event_id': swap});
    });
  });

  group('every server error code is one problem, in every method', () {
    final calls = <String, Future<void> Function(SupabaseSantaRepository)>{
      'load': (s) => s.load(swap, personId: jordan),
      'answer': (s) =>
          s.answer(swap, personId: jordan, answer: SantaAnswer.joined),
      'saveWish': (s) =>
          s.saveWish(swap, personId: jordan, wish: WishList.empty),
      'setGiftLimit': (s) => s.setGiftLimit(swap, dollars: 10),
      'addPair': (s) => s.addPair(swap, const SantaPair(sam, jordan)),
      'removePair': (s) => s.removePair(swap, const SantaPair(sam, jordan)),
      'draw': (s) => s.draw(swap),
    };

    for (final (code, status, problem) in [
      ('RD001', 400, SantaProblem.notFound),
      ('RD007', 400, SantaProblem.notFound),
      ('RD009', 400, SantaProblem.alreadyDrawn),
      ('RD010', 400, SantaProblem.tooFew),
      ('RD011', 400, SantaProblem.impossible),
      ('RD012', 400, SantaProblem.off),
      ('RD013', 400, SantaProblem.notInGroup),
      ('23514', 400, SantaProblem.badField),
      ('42501', 403, SantaProblem.refused),
      ('42501', 401, SantaProblem.refused),
      ('XX000', 500, SantaProblem.unreachable),
      ('PGRST000', 503, SantaProblem.unreachable),
    ]) {
      for (final MapEntry(key: name, value: call) in calls.entries) {
        test('$code with a $status is ${problem.name} in $name', () async {
          server.answer = (_) => postgrestError(code, status: status);
          await expectLater(call(santa), failsWith(problem));
        });
      }
    }

    for (final MapEntry(key: name, value: call) in calls.entries) {
      test('no connection is the server not reached in $name', () async {
        await server.goOffline();
        await expectLater(call(santa), failsWith(SantaProblem.unreachable));
      });
    }
  });
}
