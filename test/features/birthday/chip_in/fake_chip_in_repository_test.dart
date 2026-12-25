// The chip-in fake keeps the server's rules (bday-3, Part A), so Part B's
// screen tests see what the phone will: one chip-in per plan, the
// organiser alone changes or cancels, a cancel only while nobody else has
// paid, the total only what is marked paid, and the limits of Decided 3.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_chip_in_repository.dart';

Matcher failsWith(ChipInProblem problem) =>
    throwsA(isA<ChipInFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  test('the boards\' case: \$140 of \$220, \$80 to go, five in', () async {
    final chipIn = (await FakeChipInRepository.priya().forPlan(
      BdayPeople.priyaPlan,
    ))!;
    expect(chipIn.gift, 'Stand mixer');
    expect(chipIn.organiserName, 'Jordan');
    expect(chipIn.paidCents, 14000);
    expect(chipIn.toGoCents, 8000);
    expect(chipIn.shares, hasLength(5));
    expect(chipIn.youOrganise, isFalse);
    expect(chipIn.yourCents, isNull);
    expect(chipIn.payLinks, jordanPayLinks);
  });

  test('a plan with none reads null; the first start makes the starter '
      'its organiser and a second is refused', () async {
    final fake = FakeChipInRepository();
    expect(await fake.forPlan(BdayPeople.priyaPlan), isNull);
    await fake.start(
      BdayPeople.priyaPlan,
      gift: '  Stand mixer ',
      link: '  ',
      targetCents: 22000,
    );
    final chipIn = (await fake.forPlan(BdayPeople.priyaPlan))!;
    expect(chipIn.gift, 'Stand mixer');
    expect(chipIn.link, isNull);
    expect(chipIn.youOrganise, isTrue);
    expect(chipIn.organiserId, BdayPeople.caleb);

    final jordan = FakeChipInRepository(caller: () => BdayPeople.jordan)
      ..chipIns.addAll(fake.chipIns);
    await expectLater(
      jordan.start(BdayPeople.priyaPlan, gift: 'Vase', targetCents: 100),
      failsWith(ChipInProblem.started),
    );
  });

  test('a target of zero, an empty gift or a long link is refused', () async {
    final fake = FakeChipInRepository();
    for (final (gift, link, target) in [
      ('Mixer', null, 0),
      (' ', null, 100),
      ('Mixer', 'x' * 2001, 100),
      ('x' * 61, null, 100),
      ('Mixer', null, 1000001),
    ]) {
      await expectLater(
        fake.start(
          BdayPeople.priyaPlan,
          gift: gift,
          link: link,
          targetCents: target,
        ),
        failsWith(ChipInProblem.refused),
      );
    }
  });

  test('chipping in adds your amount, a second time changes it, and undo '
      'takes it back', () async {
    final fake = FakeChipInRepository.priya(
      now: () => DateTime.utc(2026, 12, 6),
    );
    await fake.chipIn(priyaChipInId, 3000);
    var chipIn = (await fake.forPlan(BdayPeople.priyaPlan))!;
    expect(chipIn.yourCents, 3000);
    expect(chipIn.paidCents, 17000);

    await fake.chipIn(priyaChipInId, 8000);
    chipIn = (await fake.forPlan(BdayPeople.priyaPlan))!;
    expect(chipIn.paidCents, 22000);
    expect(chipIn.toGoCents, 0);
    expect(chipIn.shares.last.paidAt, DateTime.utc(2026, 12, 6));

    await fake.chipIn(priyaChipInId, 10000);
    chipIn = (await fake.forPlan(BdayPeople.priyaPlan))!;
    expect(chipIn.paidCents, 24000, reason: 'going over is allowed');
    expect(chipIn.toGoCents, 0);

    await fake.undo(priyaChipInId);
    chipIn = (await fake.forPlan(BdayPeople.priyaPlan))!;
    expect(chipIn.yourCents, isNull);
    expect(chipIn.paidCents, 14000);

    await expectLater(
      fake.chipIn(priyaChipInId, 0),
      failsWith(ChipInProblem.refused),
    );
  });

  test('only the organiser changes or cancels, and cancels only while '
      'nobody else has paid', () async {
    String me = BdayPeople.caleb;
    final fake = FakeChipInRepository.priya(caller: () => me);
    await expectLater(
      fake.change(priyaChipInId, gift: 'Vase', targetCents: 100),
      failsWith(ChipInProblem.notOrganiser),
    );
    await expectLater(
      fake.cancel(priyaChipInId),
      failsWith(ChipInProblem.notOrganiser),
    );

    me = BdayPeople.jordan;
    await fake.change(priyaChipInId, gift: 'Mixer', targetCents: 24000);
    expect((await fake.forPlan(BdayPeople.priyaPlan))!.gift, 'Mixer');
    await expectLater(
      fake.cancel(priyaChipInId),
      failsWith(ChipInProblem.othersPaid),
    );

    fake.chipIns[BdayPeople.priyaPlan] = priyaChipIn(
      me: BdayPeople.jordan,
      shares: [priyaChipInShares.first],
    );
    await fake.cancel(priyaChipInId);
    expect(await fake.forPlan(BdayPeople.priyaPlan), isNull);
  });

  test('a hidden plan is not found, and failures and holds are kept', () async {
    final fake = FakeChipInRepository.priya()..hidden.add(BdayPeople.priyaPlan);
    await expectLater(
      fake.forPlan(BdayPeople.priyaPlan),
      failsWith(ChipInProblem.notFound),
    );
    await expectLater(
      fake.chipIn(priyaChipInId, 100),
      failsWith(ChipInProblem.notFound),
    );

    fake
      ..hidden.clear()
      ..failure = const ChipInFailure(ChipInProblem.unreachable);
    await expectLater(
      fake.undo(priyaChipInId),
      failsWith(ChipInProblem.unreachable),
    );
    expect(fake.calls, ['chipIn $priyaChipInId 100', 'undo $priyaChipInId']);
  });
}
