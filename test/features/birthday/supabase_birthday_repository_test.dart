// The birthday repository's requests (bday-1, Part A), against a stand-in
// for Supabase's REST API: which server function each method calls and
// with what, how a plan, its notes and a card are read, what Home shows by
// the server's stage, and how each server error code becomes a problem the
// screens can word. The server's own rules are in
// supabase/tests/birthday_plans_access_test.sql and
// birthday_plans_job_test.sql.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_repository.dart';
import 'package:rounds/features/birthday/data/supabase_birthday_repository.dart';

import '../../support/fake_postgrest.dart';

const usuals = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';
const bookClub = 'b00c1ab0-0000-4000-8000-000000000001';
const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';
const priya = '00000000-0000-4000-8000-000000000201';
const opening = 'aaaaaaaa-0000-4000-8000-000000000001';
const lastCall = 'aaaaaaaa-0000-4000-8000-000000000002';
const today = 'aaaaaaaa-0000-4000-8000-000000000003';
const after = 'aaaaaaaa-0000-4000-8000-000000000004';

Matcher failsWith(BirthdayProblem problem) => throwsA(
  isA<BirthdayFailure>().having((f) => f.problem, 'problem', problem),
);

Map<String, Object?> note(
  String author,
  String name,
  String words,
  String at,
) => {
  'author_id': author,
  'author_name': name,
  'words': words,
  'written_at': at,
};

Map<String, Object?> planRow(
  String id, {
  required String stage,
  bool youSigned = false,
  String? sentAt,
  List<Object?> notes = const [],
}) => {
  'id': id,
  'group_id': usuals,
  'person_id': priya,
  'person_name': 'Priya',
  'birthday': '2026-12-15',
  'opens_at': '2026-12-01T06:00:00+00:00',
  'sends_at': '2026-12-15T06:00:00+00:00',
  'closes_at': '2026-12-22T06:00:00+00:00',
  'sent_at': sentAt,
  'opened_at': null,
  'stage': stage,
  'signed_count': notes.length,
  'group_size': 7,
  'you_signed': youSigned,
  'your_note': youSigned ? 'Happy birthday!' : null,
  'notes': notes,
};

final jordanNote = note(
  jordan,
  'Jordan',
  'Cake’s on us.',
  '2026-12-01T15:00:00.123+00:00',
);
final samNote = note(sam, 'Sam', 'Another lap!', '2026-12-02T18:00:00+00:00');

Map<String, Object?> cardRow(
  String planId, {
  required String group,
  required bool today,
  String birthday = '2026-12-15',
  String? openedAt,
}) => {
  'plan_id': planId,
  'group_id': group,
  'group_name': group == usuals ? 'The Usuals' : 'Book Club',
  'group_photo_path': group == usuals ? '$usuals/photo.jpg' : null,
  'birthday': birthday,
  'sent_at': '2026-12-15T06:00:00+00:00',
  'opened_at': openedAt,
  'today': today,
  'notes': [jordanNote, samNote],
};

void main() {
  late FakePostgrest server;
  late SupabaseBirthdayRepository birthdays;

  setUp(() async {
    server = await FakePostgrest.start();
    birthdays = SupabaseBirthdayRepository(server.client);
  });
  tearDown(() => server.stop());

  void answerWith({
    List<Object?> plans = const [],
    List<Object?> cards = const [],
  }) {
    server.answer = (request) => switch (request.target) {
      'rpc/seen_birthday_plans' => (status: 200, body: plans),
      'rpc/birthday_cards' => (status: 200, body: cards),
      _ => (status: 204, body: null),
    };
  }

  SeenRequest seenAt(String target) =>
      server.seen.singleWhere((request) => request.target == target);

  group('a friend reads', () {
    test('a group\'s plans through seen_birthday_plans, as the server '
        'ordered them', () async {
      answerWith(
        plans: [
          planRow(opening, stage: 'open', notes: [jordanNote]),
          planRow(after, stage: 'after', sentAt: '2026-12-15T06:00:00+00:00'),
        ],
      );
      final plans = await birthdays.openPlans(usuals);

      final request = seenAt('rpc/seen_birthday_plans');
      expect(request.method, 'POST');
      expect(request.body, {'target_group_id': usuals, 'target_plan_id': null});
      expect([for (final p in plans) p.id], [opening, after]);
      expect(
        plans.first,
        BirthdayPlan(
          id: opening,
          groupId: usuals,
          personId: priya,
          personName: 'Priya',
          birthday: const CalendarDay(2026, 12, 15),
          opensAt: DateTime.utc(2026, 12, 1, 6),
          sendsAt: DateTime.utc(2026, 12, 15, 6),
          closesAt: DateTime.utc(2026, 12, 22, 6),
          signedCount: 1,
          groupSize: 7,
          youSigned: false,
        ),
      );
      expect(plans.last.sentAt, DateTime.utc(2026, 12, 15, 6));
    });

    test('one plan and its notes, oldest first, by the plan alone', () async {
      answerWith(
        plans: [
          planRow(
            opening,
            stage: 'open',
            youSigned: true,
            notes: [jordanNote, samNote],
          ),
        ],
      );
      final plan = await birthdays.plan(opening);
      expect(plan.youSigned, isTrue);
      expect(plan.yourNote, 'Happy birthday!');
      expect(server.seen.single.body, {
        'target_group_id': null,
        'target_plan_id': opening,
      });

      final notes = await birthdays.notes(opening);
      expect(notes, [
        BirthdayNote(
          authorId: jordan,
          authorName: 'Jordan',
          words: 'Cake’s on us.',
          writtenAt: DateTime.utc(2026, 12, 1, 15, 0, 0, 123),
        ),
        BirthdayNote(
          authorId: sam,
          authorName: 'Sam',
          words: 'Another lap!',
          writtenAt: DateTime.utc(2026, 12, 2, 18),
        ),
      ]);
    });

    test('a plan it can\'t see is not found, as is its notes', () async {
      answerWith();
      await expectLater(
        birthdays.plan(opening),
        failsWith(BirthdayProblem.notFound),
      );
      await expectLater(
        birthdays.notes(opening),
        failsWith(BirthdayProblem.notFound),
      );
    });
  });

  group('signing', () {
    test('calls sign_birthday_card with the plan and the words', () async {
      answerWith();
      await birthdays.sign(opening, '  Happy birthday!  ');
      final request = seenAt('rpc/sign_birthday_card');
      expect(request.method, 'POST');
      expect(request.body, {
        'target_plan_id': opening,
        'words': '  Happy birthday!  ',
      });
    });

    for (final (code, problem) in [
      ('RD086', BirthdayProblem.notFound),
      ('RD001', BirthdayProblem.notFound),
      ('42501', BirthdayProblem.notFound),
      ('RD087', BirthdayProblem.sent),
      ('23514', BirthdayProblem.refused),
      ('XX000', BirthdayProblem.unreachable),
    ]) {
      test('a $code is $problem', () async {
        server.answer = (_) => postgrestError(code);
        await expectLater(birthdays.sign(opening, 'Hi'), failsWith(problem));
      });
    }

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(
        birthdays.sign(opening, 'Hi'),
        failsWith(BirthdayProblem.unreachable),
      );
    });
  });

  group('Home', () {
    test('shows each plan by its stage, your card today first, and nothing '
        'in the days after', () async {
      answerWith(
        plans: [
          planRow(opening, stage: 'open'),
          planRow(lastCall, stage: 'last_call', notes: [jordanNote, samNote]),
          planRow(today, stage: 'today', sentAt: '2026-12-15T06:00:00+00:00'),
          planRow(after, stage: 'after'),
        ],
        cards: [
          cardRow(opening, group: usuals, today: true),
          cardRow(lastCall, group: bookClub, today: true),
          cardRow(after, group: usuals, today: false, birthday: '2025-12-15'),
        ],
      );
      final home = await birthdays.homeBirthdays(usuals);

      expect(
        [for (final h in home) h.runtimeType],
        [YourCard, HeadsUp, LastCall, FriendToday],
      );
      expect((home[0] as YourCard).card.planId, opening);
      expect((home[2] as LastCall).signers, [
        (id: jordan, name: 'Jordan'),
        (id: sam, name: 'Sam'),
      ]);
      expect(seenAt('rpc/seen_birthday_plans').body, {
        'target_group_id': usuals,
        'target_plan_id': null,
      });
    });

    test(
      'the day before, someone who has signed still sees the heads-up',
      () async {
        answerWith(
          plans: [planRow(lastCall, stage: 'last_call', youSigned: true)],
        );
        final home = await birthdays.homeBirthdays(usuals);
        expect(home, [isA<HeadsUp>()]);
      },
    );
  });

  group('the birthday person', () {
    test('reads every card, newest first as sent, and today\'s', () async {
      answerWith(
        cards: [
          cardRow(opening, group: usuals, today: true),
          cardRow(
            after,
            group: bookClub,
            today: false,
            birthday: '2025-12-15',
            openedAt: '2025-12-15T15:14:00+00:00',
          ),
        ],
      );
      final cards = await birthdays.myCards();
      expect(cards, [
        BirthdayCard(
          planId: opening,
          groupId: usuals,
          groupName: 'The Usuals',
          groupPhotoPath: '$usuals/photo.jpg',
          birthday: const CalendarDay(2026, 12, 15),
          notes: [
            BirthdayNote(
              authorId: jordan,
              authorName: 'Jordan',
              words: 'Cake’s on us.',
              writtenAt: DateTime.utc(2026, 12, 1, 15, 0, 0, 123),
            ),
            BirthdayNote(
              authorId: sam,
              authorName: 'Sam',
              words: 'Another lap!',
              writtenAt: DateTime.utc(2026, 12, 2, 18),
            ),
          ],
        ),
        BirthdayCard(
          planId: after,
          groupId: bookClub,
          groupName: 'Book Club',
          birthday: const CalendarDay(2025, 12, 15),
          notes: cards.last.notes,
          openedAt: DateTime.utc(2025, 12, 15, 15, 14),
        ),
      ]);
      expect(
        [for (final c in await birthdays.cardsToday()) c.planId],
        [opening],
      );
    });

    test('opening tells open_birthday_card the plan', () async {
      answerWith();
      await birthdays.markOpened(opening);
      final request = seenAt('rpc/open_birthday_card');
      expect(request.body, {'target_plan_id': opening});
    });

    test('opening a card that isn\'t theirs is not found', () async {
      server.answer = (_) => postgrestError('RD086');
      await expectLater(
        birthdays.markOpened(opening),
        failsWith(BirthdayProblem.notFound),
      );
    });

    test('an answer it can\'t read is unreachable', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'plan_id': opening},
        ],
      );
      await expectLater(
        birthdays.myCards(),
        failsWith(BirthdayProblem.unreachable),
      );
    });
  });
}
