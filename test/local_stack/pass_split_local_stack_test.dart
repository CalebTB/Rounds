// plus-3 Part B's "Done when" lines that need the real server, through the
// app's own SupabasePassSplitRepository on the real SupabaseClient, against
// the LOCAL stack, as the test people. The screens are proved against the
// fake (test/features/pass_split), and the database's own rules by
// supabase/tests/group_cost_test.sql and pass_split_notice_test.sql:
//
//   1. A buyer splits a yearly test charge among four, and the server holds
//      four shares that add up, uneven ones and people left out too.
//   2. A second test charge is asked about, with last time's people, and
//      Not this time ends it.
//   3. A member never sees any of it.
//
// Run it with the local stack up (supabase start) and a freshly reset
// database (supabase db reset):
//   flutter test --tags local_stack --run-skipped test/local_stack/pass_split_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// The test pass's switch is off from its migration, so it is turned on with
// `supabase db query`, which is local unless told otherwise. Everything the
// test checks goes through the app's repository, as the people.
//
// It splits in a group of its own, so the other local-stack files find The
// Usuals as they left it.
@Tags(['local_stack'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/pass_split/pass_cost.dart';
import 'package:rounds/features/pass_split/pass_shares.dart';
import 'package:rounds/features/pass_split/pass_split_ask.dart';
import 'package:rounds/features/pass_split/pass_split_repository.dart';
import 'package:rounds/features/pass_split/supabase_pass_split_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];

Matcher failsWith(PassSplitFailureKind kind) =>
    throwsA(isA<PassSplitFailure>().having((f) => f.kind, 'kind', kind));

/// Runs [sql] in the local database, and nowhere else.
Future<void> setUpLocally(String sql) async {
  final run = await Process.run('supabase', ['db', 'query', sql]);
  if (run.exitCode != 0) {
    throw StateError('supabase db query failed.\n${run.stderr}');
  }
}

Map<String, int> held(PassCost? cost) => {
  for (final share in cost!.shares) share.personId: share.amountCents,
};

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late PassSplitRepository sams;
  late PassSplitRepository jordans;
  late String groupId;

  /// Sam is charged for a year of the group's Rounds+: a purchase, then
  /// each time a renewal.
  Future<void> charged() => asSam.client.rpc<Object?>(
    'set_test_plus',
    params: {'group_id': groupId, 'state': 'active'},
  );

  PassSplitRepository passesOf(LocalPerson person) =>
      SupabasePassSplitRepository(person.client, personId: () => person.id);

  Future<PassSplitAsk?> asked(PassSplitRepository passes) async => [
    for (final ask in await passes.asks())
      if (ask.groupId == groupId) ask,
  ].firstOrNull;

  setUpAll(() async {
    stack = await LocalStack.find();
    final people = [
      for (final person in [sam, jordan, riley, casey, morgan])
        await stack.signInAs(person),
    ];
    for (final person in people) {
      if (await person.profiles.hasProfile(person.id)) continue;
      await person.profiles.saveProfile(
        person.id,
        ProfileDraft(
          firstName: person.person.firstName,
          birthMonth: 3,
          birthDay: 14,
        ),
      );
    }
    asSam = people.first;
    sams = passesOf(asSam);
    jordans = passesOf(people[1]);
    groupId = await asSam.crew.startGroup('Split crew');
    final invite = await asSam.crew.invite(groupId);
    for (final person in people.skip(1)) {
      await person.crew.joinGroup(invite.code);
    }
    await setUpLocally(
      "update public.app_config set value = 'true' "
      "where key = 'plus_test_switch'",
    );
    await charged();
  });
  tearDownAll(() => stack.close());

  test('line 1: split among four, the server holds four shares that add '
      'up', () async {
    final open = (await sams.cost(groupId))!;
    expect(open.isOpen, isTrue);
    final four = PassShares.even(
      totalCents: open.amountCents,
      payerId: sam.id,
      people: [sam.id, jordan.id, riley.id, casey.id],
    ).amounts;
    final expenseId = await sams.split(open.chargeId, four);

    final split = await sams.cost(groupId);
    expect(split!.expenseId, expenseId);
    expect(split.isSplit, isTrue);
    expect(split.peopleCount, 4);
    expect(held(split), four);
    expect(held(split).values.reduce((a, b) => a + b), open.amountCents);
    expect(await sams.groupOfCost(expenseId), groupId);
    await expectLater(
      sams.split(open.chargeId, four),
      failsWith(PassSplitFailureKind.alreadySplit),
    );
  });

  test('line 1: taken back and split unevenly, it still adds up', () async {
    final cost = (await sams.cost(groupId))!;
    expect(cost.canUnsplit, isTrue);
    await sams.unsplit(cost.chargeId);
    expect((await sams.cost(groupId))!.isOpen, isTrue);
    await expectLater(
      sams.unsplit(cost.chargeId),
      failsWith(PassSplitFailureKind.notSplit),
    );

    final uneven = PassShares.even(
      totalCents: cost.amountCents,
      payerId: sam.id,
      people: [sam.id, jordan.id, riley.id],
    ).type(riley.id, 1000).amounts;
    await sams.split(cost.chargeId, uneven);
    final split = await sams.cost(groupId);
    expect(held(split), uneven);
    expect(held(split).values.reduce((a, b) => a + b), cost.amountCents);
  });

  test('line 3: a member has no cost to split and is asked nothing', () async {
    expect(await jordans.cost(groupId), isNull);
    expect(await asked(jordans), isNull);
    final charge = (await sams.cost(groupId))!.chargeId;
    await expectLater(
      jordans.unsplit(charge),
      failsWith(PassSplitFailureKind.notFound),
    );
  });

  test('line 2: a second charge is asked about with last time\'s people, '
      'and Not this time ends it', () async {
    await charged();
    final ask = (await asked(sams))!;
    expect(ask.renewal, isTrue);
    expect(ask.lastPersonIds.toSet(), {sam.id, jordan.id, riley.id});
    expect(ask.lastPeopleCount, 3);
    expect(ask.chargeId, (await sams.cost(groupId))!.chargeId);

    await sams.closeAsk(ask.chargeId);
    expect(await asked(sams), isNull);
    // Closed on Home, it can still be split from the pass page.
    expect((await sams.cost(groupId))!.isOpen, isTrue);
  });
}
