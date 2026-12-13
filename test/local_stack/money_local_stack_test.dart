// Sprint 10's "Done when" lines that need the real server, through the app's
// real MoneyRepository (SupabaseMoneyRepository) on the real SupabaseClient,
// against the LOCAL stack, as the test people. The fakes' tests prove the
// screens (test/features/settle, money_tab, expense, expense_form); the
// database's own rules are supabase/tests/money_expenses_test.sql,
// money_settle_test.sql and money_access_test.sql. This proves the same
// lines through the code the app runs, in one run of the flow a friend
// would notice:
//
//   1. "$10 split three ways adds up to exactly $10, with the extra cent on
//      the payer." Sam adds $10 with Jordan and Taylor: 334 (his, born
//      paid), 333 and 333.
//   2. "Either side marks it paid, the other gets the push, and Undo puts it
//      back." Jordan marks paid: Sam has one balance_paid bell row (the
//      push itself is send-push, a phone step). Jordan undoes: the row is
//      gone and the share is unpaid again. Sam marks Jordan's side paid and
//      undoes it, the other way round.
//   3. "A second nudge on the same day is refused by the server." Sam
//      nudges Taylor, Taylor has a balance_nudge row; the second is
//      refused as nudgeTooSoon and adds no row.
//   4. "Paying the last thing you owe ends on All square." Taylor marks
//      paid: her overview has no balance and still has the cost, which is
//      what the Money tab reads as All square.
//   5. "Nobody outside the group can read a cost or a share." Alex, in no
//      group, reads no cost and no share, can't add; the group's balances,
//      mark and nudge refuse him as not a member (Sprint 16's per-group
//      functions); a signed-out caller is refused.
//
// "Pay opens Venmo and Cash App ... on real phones" and "Offline, Pay and
// Nudge can't be tapped" are not here: the first is a phone step
// (docs/sprints/sprint-10-phone-steps.md), the second is the screens' tests.
//
// Run it with the local stack up (supabase start) and a freshly reset
// database (supabase db reset: no profiles, no groups):
//   flutter test --tags local_stack --run-skipped test/local_stack/money_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It signs in as the seed's test people with the local-only password, and
// reads the address and publishable key from `supabase status`
// (test/local_stack/local_stack.dart). No key that bypasses row-level
// security.
//
// It leaves Sam owning The Usuals with Jordan and Taylor in it, Alex in no
// group, and one event with one cost on it, so a second run needs
// `supabase db reset` first (the nudge is once in 24 hours, and the ids come
// from a seeded source).
@Tags(['local_stack'])
library;

import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_repository.dart';
import 'package:rounds/features/money/supabase_money_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final taylor = testPeople[6];

final eventId = randomUuid(Random(20261220));
final expenseId = randomUuid(Random(20261221));

Matcher failsWith(MoneyFailureKind kind) =>
    throwsA(isA<MoneyFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late LocalPerson asAlex;
  late LocalPerson asTaylor;
  late MoneyRepository sams;
  late MoneyRepository jordans;
  late MoneyRepository alexs;
  late MoneyRepository taylors;
  late String groupId;

  Future<void> saveProfile(LocalPerson person, int month, int day) async {
    if (await person.profiles.hasProfile(person.id)) return;
    await person.profiles.saveProfile(
      person.id,
      ProfileDraft(
        firstName: person.person.firstName,
        birthMonth: month,
        birthDay: day,
      ),
    );
  }

  Future<void> bringIn(LocalPerson person) async {
    if (await person.crew.myGroupId(person.id) != null) return;
    final invite = await asSam.crew.invite(groupId);
    expect(await person.crew.joinGroup(invite.code), groupId);
  }

  /// The bell rows of [kind] that [person] has, newest first.
  Future<List<Map<String, dynamic>>> bell(
    LocalPerson person,
    String kind,
  ) async =>
      (await person.client
              .from('notifications')
              .select('kind, actor_id, data')
              .eq('user_id', person.id)
              .eq('kind', kind)
              .order('created_at', ascending: false))
          .cast<Map<String, dynamic>>();

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
    asTaylor = await stack.signInAs(taylor);
    sams = SupabaseMoneyRepository(asSam.client);
    jordans = SupabaseMoneyRepository(asJordan.client);
    alexs = SupabaseMoneyRepository(asAlex.client);
    taylors = SupabaseMoneyRepository(asTaylor.client);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asAlex, 11, 30);
    await saveProfile(asTaylor, 5, 9);

    var existing = await asSam.crew.myGroupId(sam.id);
    if (existing == null) {
      try {
        existing = await asSam.crew.startGroup('The Usuals');
      } on CrewFailure catch (failure) {
        fail('Sam could not start a group: ${failure.problem}');
      }
    }
    groupId = existing;
    await bringIn(asJordan);
    await bringIn(asTaylor);
    expect(
      await asAlex.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
    await asSam.events.create(
      groupId,
      EventDraft(title: 'Pizza night', day: const CalendarDay(2030, 1, 15)),
      zone: FakeTimeZone.central,
      eventId: eventId,
    );
  });
  tearDownAll(() => stack.close());

  test('line 1: \$10 split three ways is 334 on Sam and 333 and 333, exactly '
      '\$10', () async {
    final added = await sams.addExpense(
      expenseId: expenseId,
      eventId: eventId,
      amountCents: 1000,
      note: '  Pizza  ',
      people: {sam.id, jordan.id, taylor.id},
    );
    expect(added.payerId, sam.id, reason: 'whoever adds it paid it');
    expect(added.note, 'Pizza', reason: 'trimmed by the server');
    expect(added.splitCount, 3);
    expect(added.shareOf(sam.id)!.amountCents, 334);
    expect(added.shareOf(sam.id)!.paid, isTrue, reason: 'the payer is square');
    expect(added.shareOf(jordan.id)!.amountCents, 333);
    expect(added.shareOf(taylor.id)!.amountCents, 333);
    expect(added.shares.fold<int>(0, (sum, s) => sum + s.amountCents), 1000);
    expect(added.eachCents, 333);

    // Read back by another member, the same cost.
    final read = await jordans.expense(expenseId);
    expect(read.shares.map((s) => s.amountCents).toList()..sort(), [
      333,
      333,
      334,
    ]);
    expect(read.shareOf(jordan.id)!.name, 'Jordan');

    // Jordan and Taylor were told; Sam, who paid, was not.
    expect(await bell(asJordan, 'expense_new'), hasLength(1));
    expect(await bell(asTaylor, 'expense_new'), hasLength(1));
    expect(await bell(asSam, 'expense_new'), isEmpty);

    final overview = await sams.overview(MoneyScope.group(groupId));
    expect(overview.owedToYouCents, 666);
    expect(overview.youOweCents, 0);
    expect(
      (await jordans.overview(MoneyScope.group(groupId))).youOweCents,
      333,
    );
  });

  test('line 2: Jordan marks paid, Sam has a balance_paid row; Undo takes '
      'it back and the share is unpaid again', () async {
    final mark = await jordans.markPaid(
      sam.id,
      BalanceSide.youOwe,
      MoneyScope.group(groupId),
    );
    expect(mark.amountCents, 333);
    expect(mark.shareCount, 1);
    expect(mark.eventTitles, ['Pizza night']);

    final told = await bell(asSam, 'balance_paid');
    expect(told, hasLength(1));
    expect(told.single['actor_id'], jordan.id);
    expect(told.single['data']['amount_cents'], 333);
    expect(
      await bell(asJordan, 'balance_paid'),
      isEmpty,
      reason: 'the one who marked is not told',
    );

    expect((await sams.expense(expenseId)).shareOf(jordan.id)!.paid, isTrue);
    expect(
      await sams.balanceItems(jordan.id, MoneyScope.group(groupId)),
      isEmpty,
    );
    expect(
      (await sams.overview(MoneyScope.group(groupId))).owedToYouCents,
      333,
      reason: 'Taylor',
    );
    // From then on the cost can't be changed or deleted.
    await expectLater(
      sams.deleteExpense(expenseId),
      failsWith(MoneyFailureKind.alreadyPaid),
    );
    // A second mark finds nothing left.
    await expectLater(
      jordans.markPaid(sam.id, BalanceSide.youOwe, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.nothingToMark),
    );

    await jordans.undoPaid(mark);
    expect(await bell(asSam, 'balance_paid'), isEmpty);
    final back = (await sams.expense(expenseId)).shareOf(jordan.id)!;
    expect(back.paid, isFalse);
    expect(back.markedBy, isNull);
    expect(
      (await sams.overview(MoneyScope.group(groupId))).owedToYouCents,
      666,
    );
    expect(
      (await jordans.overview(MoneyScope.group(groupId))).youOweCents,
      333,
    );
    // Undo twice finds nothing.
    await expectLater(
      jordans.undoPaid(mark),
      failsWith(MoneyFailureKind.nothingToMark),
    );

    // The other side marks it too, and that one is Jordan's to be told of.
    final bySam = await sams.markPaid(
      jordan.id,
      BalanceSide.owedToYou,
      MoneyScope.group(groupId),
    );
    expect(bySam.amountCents, 333);
    final jordanTold = await bell(asJordan, 'balance_paid');
    expect(jordanTold, hasLength(1));
    expect(jordanTold.single['actor_id'], sam.id);
    await sams.undoPaid(bySam);
    expect(await bell(asJordan, 'balance_paid'), isEmpty);
    expect(
      (await jordans.overview(MoneyScope.group(groupId))).youOweCents,
      333,
    );
  });

  test('line 3: Sam nudges Taylor once; a second nudge the same day is '
      'refused and adds nothing', () async {
    await sams.nudge(taylor.id, MoneyScope.group(groupId));
    final nudges = await bell(asTaylor, 'balance_nudge');
    expect(nudges, hasLength(1));
    expect(nudges.single['actor_id'], sam.id);
    expect(nudges.single['data']['amount_cents'], 333);
    expect(
      (await sams.overview(
        MoneyScope.group(groupId),
      )).balanceWith(taylor.id)!.nudgedAt,
      isNotNull,
      reason: 'the screen reads "Nudged today" from this',
    );

    await expectLater(
      sams.nudge(taylor.id, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.nudgeTooSoon),
    );
    expect(await bell(asTaylor, 'balance_nudge'), hasLength(1));

    // Nudging is for what someone owes you: Taylor owes Sam, not the other
    // way round.
    await expectLater(
      taylors.nudge(sam.id, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.nothingToNudge),
    );
  });

  test('line 4: Taylor marks the last thing she owes and her overview is all '
      'square', () async {
    expect(
      (await taylors.overview(MoneyScope.group(groupId))).youOweCents,
      333,
    );
    expect(
      (await taylors.overview(MoneyScope.group(groupId))).allSquare,
      isFalse,
    );

    await taylors.markPaid(
      sam.id,
      BalanceSide.youOwe,
      MoneyScope.group(groupId),
    );
    final after = await taylors.overview(MoneyScope.group(groupId));
    expect(after.balances, isEmpty);
    expect(after.youOweCents, 0);
    expect(after.activity, hasLength(1), reason: 'the cost is still there');
    expect(after.allSquare, isTrue);
    expect(after.noCosts, isFalse);
    expect(await bell(asSam, 'balance_paid'), hasLength(1));
    // Sam is still owed by Jordan: nothing is netted across people.
    final samsView = await sams.overview(MoneyScope.group(groupId));
    expect(samsView.owedToYouCents, 333);
    expect(samsView.allSquare, isFalse);
  });

  test('line 5: someone in no group reads no cost or share, can\'t add, mark '
      'or nudge, and a signed-out caller is refused', () async {
    // Sprint 16: the group's balances refuse someone not in it.
    await expectLater(
      alexs.overview(MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.notMember),
    );
    expect(await alexs.eventCosts(eventId), isEmpty);
    await expectLater(
      alexs.balanceItems(sam.id, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.notMember),
    );
    expect(await asAlex.client.from('expenses').select('id'), isEmpty);
    expect(
      await asAlex.client.from('expense_shares').select('user_id'),
      isEmpty,
    );
    await expectLater(
      alexs.addExpense(
        expenseId: randomUuid(Random(9)),
        eventId: eventId,
        amountCents: 1000,
        note: 'Sneaky',
        people: {alex.id, sam.id},
      ),
      failsWith(MoneyFailureKind.notFound),
    );
    await expectLater(
      alexs.markPaid(sam.id, BalanceSide.youOwe, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.notMember),
    );
    await expectLater(
      alexs.nudge(jordan.id, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.notMember),
    );
    // Not by writing the tables, either.
    await expectLater(
      asAlex.client.from('expenses').insert({
        'id': randomUuid(Random(10)),
        'event_id': eventId,
        'payer_id': alex.id,
        'amount_cents': 100,
        'note': 'Direct',
      }),
      throwsA(isA<PostgrestException>()),
    );
    // Jordan, a member, can't write them directly either.
    await expectLater(
      asJordan.client
          .from('expense_shares')
          .update({'paid_at': DateTime.now().toUtc().toIso8601String()})
          .eq('expense_id', expenseId),
      throwsA(isA<PostgrestException>()),
    );
    expect((await sams.expense(expenseId)).shareOf(jordan.id)!.paid, isFalse);

    // Signed out: refused.
    final signedOut = stack.signedOut();
    final nobody = SupabaseMoneyRepository(signedOut);
    await expectLater(
      nobody.markPaid(sam.id, BalanceSide.youOwe, MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.notMember),
    );
    await expectLater(
      signedOut.from('expenses').select(),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      signedOut.from('expense_shares').select(),
      throwsA(isA<PostgrestException>()),
    );
  });

  // The two reads that run their two requests together (overview and
  // expense) must still tell the screen why, as every other call does.
  test('line 5: a cost nobody in the group can see reads as notFound, and a '
      'signed-out overview as notMember, never a raw error', () async {
    await expectLater(
      alexs.expense(expenseId),
      failsWith(MoneyFailureKind.notFound),
    );
    final nobody = SupabaseMoneyRepository(stack.signedOut());
    await expectLater(
      nobody.overview(MoneyScope.group(groupId)),
      failsWith(MoneyFailureKind.notMember),
    );
  });
}
