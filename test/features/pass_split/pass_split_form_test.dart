// The split screen's state (plus-3, Part B): who starts in, what a send
// does, and changing a split that is there already.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/pass_split/pass_split_form.dart';
import 'package:rounds/features/pass_split/pass_split_repository.dart';

import '../../support/fake_pass_split_repository.dart';

CrewMember member(String id) =>
    CrewMember.onEvent(id: id, firstName: id, joinOrder: 0);

void main() {
  late FakePassSplitRepository passes;
  late String chargeId;

  setUp(() {
    passes = FakePassSplitRepository(caller: () => 'you');
    chargeId = passes.charge('g', buyerId: 'you', amountCents: 1000).chargeId;
  });

  PassSplitForm form({
    List<String> members = const ['b', 'you', 'c', 'd'],
    Iterable<String>? startIn,
    Map<String, int>? startAmounts,
  }) {
    final made = PassSplitForm(
      chargeId: chargeId,
      totalCents: 1000,
      buyerId: 'you',
      members: [for (final id in members) member(id)],
      startIn: startIn,
      startAmounts: startAmounts,
    );
    addTearDown(made.dispose);
    return made;
  }

  test('everyone starts in, the buyer first', () {
    final split = form();
    expect(split.members.first.id, 'you');
    expect(split.count, 4);
    expect(split.shares.amounts, {'you': 250, 'b': 250, 'c': 250, 'd': 250});
  });

  test('a renewal starts with last time\'s people still here', () {
    final split = form(startIn: ['you', 'c', 'gone']);
    expect(split.count, 2);
    expect(split.isIn('c'), isTrue);
    expect(split.isIn('b'), isFalse);
  });

  test('with nobody of last time left, everyone starts in', () {
    expect(form(startIn: ['you', 'gone']).count, 4);
  });

  test(
    'the buyer can\'t be left out, and nobody else in can\'t be sent',
    () async {
      final split = form()
        ..toggle('you')
        ..toggle('b')
        ..toggle('c')
        ..toggle('d');
      expect(split.isIn('you'), isTrue);
      expect(split.ready, isFalse);
      expect(await split.send(passes), isA<PassSplitSkipped>());
      expect(passes.sent, isEmpty);
    },
  );

  test('sends the shares as they stand', () async {
    final split = form()
      ..toggle('d')
      ..changeShares()
      ..type('b', 500);
    final done = await split.send(passes) as PassSplitDone;
    expect(passes.sent.single, {'you': 250, 'b': 500, 'c': 250});
    expect(done.amounts, passes.sent.single);
    expect(done.expenseId, passes.costNow('g')!.expenseId);
  });

  test('a second send while the first is out does nothing', () async {
    passes.hold = Completer();
    final split = form();
    final first = split.send(passes);
    expect(split.saving, isTrue);
    expect(await split.send(passes), isA<PassSplitSkipped>());
    split.toggle('b');
    expect(split.isIn('b'), isTrue);
    passes.hold!.complete();
    expect(await first, isA<PassSplitDone>());
    expect(passes.sent, hasLength(1));
  });

  test('already split counts as done', () async {
    passes.splitFailure = PassSplitFailureKind.alreadySplit;
    final done = await form().send(passes) as PassSplitDone;
    expect(done.expenseId, isNull);
  });

  test('someone leaving is out, and typed amounts start again', () {
    final split = form()
      ..changeShares()
      ..type('b', 700)
      ..groupIsNow([
        for (final id in ['you', 'c', 'd', 'new']) member(id),
      ]);
    expect(split.listed, isTrue);
    expect(split.shares.amounts, {'you': 334, 'c': 333, 'd': 333});
    expect(split.isIn('new'), isFalse);
  });

  group('changing a split', () {
    const was = {'you': 200, 'b': 600, 'c': 200};

    setUp(() => passes.split(chargeId, was).then((_) => passes.sent.clear()));

    test('starts from its people and its shares', () {
      final split = form(startAmounts: was);
      expect(split.listed, isTrue);
      expect(split.shares.amounts, was);
      expect(split.isIn('d'), isFalse);
    });

    test('takes the old one back, then makes the new one', () async {
      final split = form(startAmounts: was)..makeEven();
      expect(await split.send(passes), isA<PassSplitDone>());
      expect(passes.undone, [chargeId]);
      expect(passes.sent.single, {'you': 334, 'b': 333, 'c': 333});
      expect(split.undone, isFalse);
    });

    test('half way, it says so, and only the rest is sent again', () async {
      final split = form(startAmounts: was);
      passes.splitFailure = PassSplitFailureKind.offline;
      final first = await split.send(passes) as PassSplitNotDone;
      expect(first.kind, PassSplitFailureKind.offline);
      expect(split.undone, isTrue);

      passes.splitFailure = null;
      expect(await split.send(passes), isA<PassSplitDone>());
      expect(passes.undone, hasLength(1));
      expect(split.undone, isFalse);
    });

    test('a share paid meanwhile leaves the old one alone', () async {
      passes.paid('g', 'b');
      final split = form(startAmounts: was);
      final not = await split.send(passes) as PassSplitNotDone;
      expect(not.kind, PassSplitFailureKind.sharePaid);
      expect(split.undone, isFalse);
      expect(passes.sent, isEmpty);
    });
  });
}
