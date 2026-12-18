import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/after_home/after_home_gate.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/features/birthday/birthday_repository.dart';
import 'package:rounds/features/birthday/day/birthday_envelope_show.dart';
import 'package:rounds/features/birthday/day/birthday_envelopes.dart';
import 'package:rounds/features/birthday/day/envelope_memory.dart';
import 'package:rounds/features/tour/tour_offer_show.dart';
import 'package:rounds/features/whats_new/seen/whats_new_show.dart';

import '../../../support/fake_birthday_repository.dart';
import 'day_kit.dart';

/// When the birthday person's envelopes come up (bday-1, Builds 13 and
/// Decided 11 and 14; Done when 8): once per card on this phone, one after
/// the other, and first in the after-Home gate's line.
void main() {
  late BuildContext context;
  late FakeBirthdayRepository birthdays;
  late MemoryEnvelopeMemory memory;
  late FakeCardOpener opener;

  setUp(() {
    birthdays = FakeBirthdayRepository.priya(caller: () => BdayPeople.priya);
    memory = MemoryEnvelopeMemory();
    opener = FakeCardOpener();
  });

  BirthdayEnvelopes envelopes({String? personId = BdayPeople.priya}) =>
      BirthdayEnvelopes(
        personId: personId,
        repository: birthdays,
        memory: memory,
        opener: opener,
      );

  Future<void> pumpHome(WidgetTester tester) => tester.pumpWidget(
    Builder(
      builder: (built) {
        context = built;
        return const SizedBox();
      },
    ),
  );

  group('what is due', () {
    test('a card sent today is due until its envelope has come up', () async {
      final them = envelopes();
      expect(await them.due(), [priyaCard()]);
      await memory.remember(BdayPeople.priya, BdayPeople.priyaPlan);
      expect(await them.due(), isEmpty);
    });

    test('nothing for a friend with no card today, or with nobody signed '
        'in', () async {
      final friends = FakeBirthdayRepository.priya();
      final them = BirthdayEnvelopes(
        personId: BdayPeople.caleb,
        repository: friends,
        memory: memory,
        opener: opener,
      );
      expect(await them.due(), isEmpty);
      expect(await envelopes(personId: null).due(), isEmpty);
    });

    test('a failed read is nothing due: Home’s card still holds it', () async {
      birthdays.readFailure = const BirthdayFailure(
        BirthdayProblem.unreachable,
      );
      expect(await envelopes().due(), isEmpty);
    });

    test(
      'one person’s envelopes are not another’s on the same phone',
      () async {
        await memory.remember(BdayPeople.caleb, BdayPeople.priyaPlan);
        expect(await envelopes().due(), [priyaCard()]);
      },
    );
  });

  group('bringing them up', () {
    testWidgets('Decided 14: each is remembered as it rises, before it is '
        'closed, so Later or a crash never brings it back', (tester) async {
      await pumpHome(tester);
      opener.hold = Completer<void>();
      final them = envelopes();
      final showing = them.showDue(context);
      await tester.pump();
      expect(opener.opens.single.planId, BdayPeople.priyaPlan);
      expect(opener.opens.single.fromWindow, isFalse);
      expect(opener.opens.single.place, isNull, reason: 'one card, no place');
      expect(await memory.shown(BdayPeople.priya), {BdayPeople.priyaPlan});
      expect(them.showing, isTrue);
      expect(await them.due(), isEmpty, reason: 'nothing while showing');

      opener.hold!.complete();
      expect(await showing, 1);
      expect(them.showing, isFalse);
      expect(await them.showDue(context), 0, reason: 'never twice');
      expect(opener.opens, hasLength(1));
    });

    testWidgets('Decided 11: in two groups, one envelope each, the second '
        'only once the first has closed', (tester) async {
      await pumpHome(tester);
      birthdays.today[BdayPeople.priya] = [priyaCard(), climbingCard];
      opener.hold = Completer<void>();
      final them = envelopes();
      final showing = them.showDue(context);
      await tester.pump();
      expect(opener.opens.map((o) => o.planId), [BdayPeople.priyaPlan]);

      final first = opener.hold!;
      opener.hold = null;
      first.complete();
      expect(await showing, 2);
      expect(opener.opens.map((o) => o.planId), [
        BdayPeople.priyaPlan,
        climbingCard.planId,
      ]);
      expect(opener.opens.map((o) => o.place), [
        (at: 1, of: 2),
        (at: 2, of: 2),
      ], reason: '"1 OF 2", then "2 OF 2"');
    });

    testWidgets('on a cold start the first envelope is already up and the '
        'next rises; otherwise each rises', (tester) async {
      await pumpHome(tester);
      birthdays.today[BdayPeople.priya] = [priyaCard(), climbingCard];
      expect(await envelopes().showDue(context, rise: false), 2);
      expect(opener.opens.map((o) => o.rise), [false, true]);

      opener.opens.clear();
      memory = MemoryEnvelopeMemory();
      expect(await envelopes().showDue(context), 2);
      expect(opener.opens.map((o) => o.rise), [true, true]);
    });

    testWidgets('a second ask while they are up brings nothing up', (
      tester,
    ) async {
      await pumpHome(tester);
      opener.hold = Completer<void>();
      final them = envelopes();
      final first = them.showDue(context);
      await tester.pump();
      expect(await them.showDue(context), 0);
      opener.hold!.complete();
      await first;
      expect(opener.opens, hasLength(1));
    });
  });

  group('in the after-Home gate', () {
    test('the envelope is first in line, ahead of the tour and What’s new', () {
      expect(BirthdayEnvelopeShow.place, lessThan(TourOfferShow.place));
      expect(TourOfferShow.place, lessThan(WhatsNewShow.place));
      expect(
        BirthdayEnvelopeShow(envelopes()).order,
        BirthdayEnvelopeShow.place,
      );
    });

    testWidgets('Part E’s Done when: the envelope takes an open ahead of a '
        'due What’s new, which waits', (tester) async {
      await pumpHome(tester);
      final whatsNew = _Show(WhatsNewShow.place);
      final envelope = BirthdayEnvelopeShow(envelopes());
      final gate = AfterHomeGate([whatsNew, envelope]);

      expect(await gate.arrived(context), same(envelope));
      expect(opener.opens.single.planId, BdayPeople.priyaPlan);
      expect(
        opener.opens.single.rise,
        isFalse,
        reason: 'the gate opened by a cold start: already up',
      );
      expect(whatsNew.shown, 0);
      expect(whatsNew.asked, 0);
    });

    testWidgets('after setup the envelope rises', (tester) async {
      await pumpHome(tester);
      await BirthdayEnvelopeShow(
        envelopes(),
      ).show(context, AfterHomeDoor.afterSetup);
      expect(opener.opens.single.rise, isTrue);
    });

    testWidgets('with no card today, What’s new has the open', (tester) async {
      await pumpHome(tester);
      birthdays.today.clear();
      final whatsNew = _Show(WhatsNewShow.place);
      final gate = AfterHomeGate([whatsNew, BirthdayEnvelopeShow(envelopes())]);

      expect(await gate.arrived(context), same(whatsNew));
      expect(opener.opens, isEmpty);
    });

    testWidgets('once its envelope has come up, a later open is What’s '
        'new’s', (tester) async {
      await pumpHome(tester);
      await memory.remember(BdayPeople.priya, BdayPeople.priyaPlan);
      final whatsNew = _Show(WhatsNewShow.place);
      final gate = AfterHomeGate([whatsNew, BirthdayEnvelopeShow(envelopes())]);

      expect(await gate.arrived(context), same(whatsNew));
      expect(opener.opens, isEmpty);
    });
  });
}

class _Show implements AfterHomeShow {
  _Show(this.order);

  @override
  final int order;
  int asked = 0;
  int shown = 0;

  @override
  Future<bool> isDue() async {
    asked++;
    return true;
  }

  @override
  Future<void> show(BuildContext context, AfterHomeDoor door) async => shown++;
}
