// Chat piece 6, Part B: the answers half of nudges-1's event_waiting, as
// the host's card row reads it, and when its Nudge comes back.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';

const alex = '00000000-0000-4000-8000-000000000003';
const mia = '00000000-0000-4000-8000-000000000005';

void main() {
  final now = DateTime.utc(2026, 11, 28, 18);

  test('reads the answer list and when Nudge all comes back', () {
    final waiting = CardWaiting.fromJson({
      'answer': [
        {
          'user_id': alex,
          'display_name': 'Alex',
          'avatar_path': null,
          'asked_at': '2026-11-23T18:00:00+00:00',
          'nudged_at': null,
        },
        {
          'user_id': mia,
          'display_name': 'Mia',
          'avatar_path': 'mia/1.jpg',
          'asked_at': '2026-11-23T18:00:00+00:00',
          'nudged_at': '2026-11-28T10:00:00+00:00',
        },
      ],
      'pay': [
        {
          'user_id': alex,
          'display_name': 'Alex',
          'avatar_path': null,
          'amount_cents': 1600,
          'nudged_at': null,
        },
      ],
      'bring': <Object>[],
      'people_count': 2,
      'nudge_all_back_at': '2026-11-29T09:00:00+00:00',
      'auto': {
        'answers': false,
        'payments': false,
        'bring': false,
        'every_days': 2,
      },
    });
    expect(waiting.people, [
      const CardWaitingPerson(id: alex, name: 'Alex'),
      CardWaitingPerson(
        id: mia,
        name: 'Mia',
        nudgedAt: DateTime.utc(2026, 11, 28, 10),
      ),
    ]);
    expect(waiting.nudgeAllBackAt, DateTime.utc(2026, 11, 29, 9));
  });

  group('backAt', () {
    test('null when nobody was nudged', () {
      const waiting = CardWaiting(
        people: [CardWaitingPerson(id: alex, name: 'Alex')],
      );
      expect(waiting.backAt(now), isNull);
    });

    test("the host's Nudge all time while it is still to come", () {
      final waiting = CardWaiting(
        people: const [CardWaitingPerson(id: alex, name: 'Alex')],
        nudgeAllBackAt: now.add(const Duration(hours: 3)),
      );
      expect(waiting.backAt(now), now.add(const Duration(hours: 3)));
      expect(waiting.backAt(now.add(const Duration(hours: 3))), isNull);
    });

    test(
      'once everyone had an answer nudge today, when the first runs out',
      () {
        final waiting = CardWaiting(
          people: [
            CardWaitingPerson(
              id: alex,
              name: 'Alex',
              nudgedAt: now.subtract(const Duration(hours: 2)),
            ),
            CardWaitingPerson(
              id: mia,
              name: 'Mia',
              nudgedAt: now.subtract(const Duration(hours: 5)),
            ),
          ],
        );
        expect(waiting.backAt(now), now.add(const Duration(hours: 19)));
      },
    );

    test('one person not nudged today leaves Nudge ready', () {
      final waiting = CardWaiting(
        people: [
          CardWaitingPerson(
            id: alex,
            name: 'Alex',
            nudgedAt: now.subtract(const Duration(hours: 2)),
          ),
          CardWaitingPerson(
            id: mia,
            name: 'Mia',
            nudgedAt: now.subtract(const Duration(hours: 25)),
          ),
        ],
      );
      expect(waiting.backAt(now), isNull);
    });
  });
}
