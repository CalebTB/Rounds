import 'dart:async';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/money/balance.dart';
import 'package:rounds/features/money/cost_kind.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_repository.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/paid_mark.dart';
import 'package:rounds/features/money/pass_charge.dart';
import 'package:rounds/features/money/pay_links.dart';

/// A group to seed with ([FakeMoneyRepository.markPaid] in a test's set
/// up): a cost on an event `eventGroups` doesn't name counts in it too.
const seedGroup = 'seed-group';

/// Money in memory, worked out as the server does: a cost is split evenly
/// between the people in, in whole cents, with the leftover cents on the
/// payer's row when the payer is in; the payer's row is born paid. Mark as
/// paid marks every unpaid share on one side between two people.
///
/// [me] says who is signed in (pass the fake auth's current id). Seed with
/// [put] or [split], [putPayLinks] and [nudgedAt]. [failure] makes every call
/// fail with it; while [hold] is set every write waits on it first. Each
/// write is kept in its list, and [emitChange] fires [changes].
///
/// Balances are per group (Sprint 16): [eventGroups] puts an event's costs
/// in one group; a cost on an event it doesn't name counts in every group,
/// so a test of one group needn't name it. Each group asked for is kept in
/// [groupsAsked].
///
/// A Rounds+ pass's cost ([splitPass], plus-3) is in one group and on no
/// event, with the server's stand-in for a note, which no screen may show.
class FakeMoneyRepository implements MoneyRepository {
  FakeMoneyRepository({required this.me, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final String? Function() me;
  final DateTime Function() _now;

  final _expenses = <String, Expense>{};
  final _payLinks = <String, PayLinks>{};

  /// When each person was last nudged about money, as `money_balances`
  /// says; seed it for nudges before the test began.
  final nudgedAt = <String, DateTime>{};

  /// Everyone nudged during the test, in order, and the group each was
  /// nudged in.
  final nudged = <String>[];
  final nudgedIn = <String>[];

  /// Which group each event is in, by event id.
  final eventGroups = <String, String>{};

  /// The group every overview, balance-items, mark, undo and nudge call
  /// named, in order.
  final groupsAsked = <String>[];

  /// Every Mark as paid and Undo, in order.
  final marks = <PaidMark>[];
  final undone = <PaidMark>[];

  /// Every cost deleted, by id.
  final deleted = <String>[];

  MoneyFailureKind? failure;
  Completer<void>? hold;

  /// How many times the overview was read.
  int overviewReads = 0;

  final _changes = StreamController<void>.broadcast();

  String get _me =>
      me() ?? (throw const MoneyFailure(MoneyFailureKind.notMember));

  /// Adds or replaces [expense] as it is, shares and all.
  void put(Expense expense) => _expenses[expense.id] = expense;

  /// A cost [payerId] paid, split as the server splits it between [people].
  Expense split({
    required String id,
    required String eventId,
    required String eventTitle,
    required String payerId,
    required int amountCents,
    required String note,
    required List<String> people,
    DateTime? createdAt,
  }) {
    final expense = _split(
      id: id,
      eventId: eventId,
      eventTitle: eventTitle,
      payerId: payerId,
      amountCents: amountCents,
      note: note,
      people: people,
      createdAt: createdAt ?? _now().toUtc(),
    );
    put(expense);
    return expense;
  }

  /// The note on a pass's cost. The server's stand-in reads as the app's own
  /// words do; this one doesn't, so a test can tell it is never shown.
  static const passNote = 'Rounds pass';

  /// A Rounds+ pass's cost in [groupId] that [buyerId] split, with the
  /// [shares] given, in cents; the buyer's own is born paid. Without a
  /// [charge] its plan and day aren't known.
  Expense splitPass({
    required String id,
    required String groupId,
    required String buyerId,
    required Map<String, int> shares,
    PassCharge? charge,
    DateTime? createdAt,
  }) {
    final at = createdAt ?? _now().toUtc();
    final expense = Expense(
      id: id,
      kind: CostKind.pass,
      eventId: null,
      eventTitle: null,
      passCharge: charge,
      payerId: buyerId,
      amountCents: shares.values.fold(0, (sum, cents) => sum + cents),
      note: passNote,
      createdAt: at,
      shares: [
        for (final MapEntry(key: person, value: cents) in shares.entries)
          ExpenseShare(
            personId: person,
            amountCents: cents,
            paidAt: person == buyerId ? at : null,
            markedBy: person == buyerId ? buyerId : null,
          ),
      ],
    );
    _passGroups[id] = groupId;
    put(expense);
    return expense;
  }

  /// Which group each pass's cost is in, by its id.
  final _passGroups = <String, String>{};

  void putPayLinks(String personId, PayLinks links) =>
      _payLinks[personId] = links;

  void emitChange() => _changes.add(null);

  Expense? stored(String id) => _expenses[id];

  Future<void> _ready() async {
    await hold?.future;
    final kind = failure;
    if (kind != null) throw MoneyFailure(kind);
  }

  Expense _split({
    required String id,
    required String eventId,
    required String eventTitle,
    required String payerId,
    required int amountCents,
    required String note,
    required List<String> people,
    required DateTime createdAt,
  }) {
    final others = people.where((p) => p != payerId).toList();
    if (others.isEmpty || amountCents <= 0) {
      throw const MoneyFailure(MoneyFailureKind.refused);
    }
    final payerIn = people.contains(payerId);
    final each = amountCents ~/ people.length;
    final leftover = amountCents - each * people.length;
    return Expense(
      id: id,
      eventId: eventId,
      eventTitle: eventTitle,
      payerId: payerId,
      amountCents: amountCents,
      note: note,
      createdAt: createdAt,
      shares: [
        if (payerIn)
          ExpenseShare(
            personId: payerId,
            amountCents: each + leftover,
            paidAt: createdAt,
            markedBy: payerId,
          ),
        for (final person in others)
          ExpenseShare(
            personId: person,
            amountCents: each,
            paidAt: null,
            markedBy: null,
          ),
      ],
    );
  }

  List<Expense> get _newestFirst =>
      _expenses.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  String _name(String personId) {
    for (final person in testPeople) {
      if (person.id == personId) return person.firstName;
    }
    return names[personId] ?? personId;
  }

  /// First names beyond the seven test people's.
  final names = <String, String>{};

  bool _inGroup(Expense expense, String groupId) =>
      expense.kind == CostKind.pass
      ? _passGroups[expense.id] == groupId
      : (eventGroups[expense.eventId] ?? groupId) == groupId;

  static bool _on(Expense expense, String eventId) =>
      expense.kind == CostKind.event && expense.eventId == eventId;

  /// The title of the event it is on; null for a pass's cost.
  static String? _titleOf(Expense expense) =>
      expense.kind == CostKind.event ? expense.eventTitle : null;

  static String? _eventOf(Expense expense) =>
      expense.kind == CostKind.event ? expense.eventId : null;

  /// A one-off's scope holds its own event's costs alone (Sprint 17).
  bool _inScope(Expense expense, MoneyScope scope) => scope.eventId != null
      ? _on(expense, scope.eventId!)
      : _inGroup(expense, scope.groupId!);

  /// What [groupsAsked] notes for [scope]: the group, or the one-off.
  static String _asked(MoneyScope scope) => scope.groupId ?? scope.eventId!;

  /// The pay links of someone on a one-off asked for, by event.
  final payLinksOnEvent = <String>[];

  List<Expense> _mine(String me, MoneyScope scope) => _newestFirst
      .where((e) => _inScope(e, scope))
      .where((e) => e.payerId == me || e.shareOf(me) != null)
      .toList();

  bool _owed(
    Expense expense,
    ExpenseShare share,
    String me,
    String other,
    BalanceSide side,
  ) =>
      !share.paid &&
      switch (side) {
        BalanceSide.youOwe => expense.payerId == other && share.personId == me,
        BalanceSide.owedToYou =>
          expense.payerId == me && share.personId == other,
      };

  @override
  Future<MoneyOverview> overview(MoneyScope scope) async {
    overviewReads++;
    groupsAsked.add(_asked(scope));
    await _ready();
    final me = _me;
    final mine = _mine(me, scope);
    final youOwe = <String, int>{};
    final owedToYou = <String, int>{};
    for (final expense in mine) {
      for (final share in expense.shares) {
        if (share.paid) continue;
        if (share.personId == me && expense.payerId != me) {
          youOwe.update(
            expense.payerId,
            (c) => c + share.amountCents,
            ifAbsent: () => share.amountCents,
          );
        } else if (expense.payerId == me) {
          owedToYou.update(
            share.personId,
            (c) => c + share.amountCents,
            ifAbsent: () => share.amountCents,
          );
        }
      }
    }
    return MoneyOverview(
      balances: [
        for (final person in {...youOwe.keys, ...owedToYou.keys})
          Balance(
            personId: person,
            name: _name(person),
            youOweCents: youOwe[person] ?? 0,
            owedToYouCents: owedToYou[person] ?? 0,
            nudgedAt: nudgedAt[person],
          ),
      ],
      activity: [
        for (final expense in mine)
          ActivityItem(
            expenseId: expense.id,
            kind: expense.kind,
            eventId: _eventOf(expense),
            eventTitle: _titleOf(expense),
            payerId: expense.payerId,
            payerName: _name(expense.payerId),
            amountCents: expense.amountCents,
            note: expense.note,
            createdAt: expense.createdAt,
            peopleCount: expense.splitCount,
            myShareCents: expense.shareOf(me)?.amountCents,
            myPaidAt: expense.shareOf(me)?.paidAt,
            owedToMeCents: expense.payerId == me
                ? expense.shares
                      .where((s) => !s.paid && s.personId != me)
                      .fold(0, (sum, s) => sum + s.amountCents)
                : 0,
            unpaidPersonIds: [
              for (final share in expense.shares)
                if (!share.paid) share.personId,
            ],
          ),
      ],
    );
  }

  @override
  Future<List<BalanceItem>> balanceItems(
    String personId,
    MoneyScope scope,
  ) async {
    groupsAsked.add(_asked(scope));
    await _ready();
    final me = _me;
    return [
      for (final expense in _mine(me, scope))
        for (final share in expense.shares)
          for (final side in BalanceSide.values)
            if (_owed(expense, share, me, personId, side))
              BalanceItem(
                expenseId: expense.id,
                kind: expense.kind,
                eventId: _eventOf(expense),
                eventTitle: _titleOf(expense),
                passCharge: expense.passCharge,
                note: expense.note,
                expenseCents: expense.amountCents,
                peopleCount: expense.splitCount,
                shareCents: share.amountCents,
                side: side,
                createdAt: expense.createdAt,
              ),
    ];
  }

  @override
  Future<Expense> expense(String expenseId) async {
    await _ready();
    final expense =
        _expenses[expenseId] ??
        (throw const MoneyFailure(MoneyFailureKind.notFound));
    return withShares(expense, [
      for (final share in expense.shares)
        ExpenseShare(
          personId: share.personId,
          name: _name(share.personId),
          amountCents: share.amountCents,
          paidAt: share.paidAt,
          markedBy: share.markedBy,
        ),
    ]);
  }

  @override
  Future<List<Expense>> eventCosts(String eventId) async {
    await _ready();
    return _newestFirst.where((e) => _on(e, eventId)).toList();
  }

  /// The title [addExpense] gives a cost on an event it has never seen.
  final eventTitles = <String, String>{};

  @override
  Future<Expense> addExpense({
    required String expenseId,
    required String eventId,
    required int amountCents,
    required String note,
    required Set<String> people,
  }) async {
    await _ready();
    if (_expenses.containsKey(expenseId)) {
      throw const MoneyFailure(MoneyFailureKind.refused);
    }
    return split(
      id: expenseId,
      eventId: eventId,
      eventTitle: eventTitles[eventId] ?? eventId,
      payerId: _me,
      amountCents: amountCents,
      note: note,
      people: people.toList(),
    );
  }

  Expense _changeable(String expenseId) {
    final expense =
        _expenses[expenseId] ??
        (throw const MoneyFailure(MoneyFailureKind.notFound));
    if (expense.payerId != _me) {
      throw const MoneyFailure(MoneyFailureKind.notPayer);
    }
    if (expense.locked) throw const MoneyFailure(MoneyFailureKind.alreadyPaid);
    return expense;
  }

  @override
  Future<Expense> changeExpense({
    required String expenseId,
    required String eventId,
    required int amountCents,
    required String note,
    required Set<String> people,
  }) async {
    await _ready();
    final before = _changeable(expenseId);
    return split(
      id: expenseId,
      eventId: eventId,
      eventTitle: eventId == before.eventId
          ? before.eventTitle
          : eventTitles[eventId] ?? eventId,
      payerId: before.payerId,
      amountCents: amountCents,
      note: note,
      people: people.toList(),
      createdAt: before.createdAt,
    );
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    await _ready();
    _changeable(expenseId);
    _expenses.remove(expenseId);
    deleted.add(expenseId);
  }

  @override
  Future<PaidMark> markPaid(
    String personId,
    BalanceSide side,
    MoneyScope scope,
  ) async {
    groupsAsked.add(_asked(scope));
    await _ready();
    final me = _me;
    final at = _now().toUtc();
    final titles = <String>[];
    var total = 0;
    var count = 0;
    var passes = 0;
    for (final expense in _newestFirst) {
      if (!_inScope(expense, scope)) continue;
      var changed = false;
      final shares = <ExpenseShare>[];
      for (final share in expense.shares) {
        if (_owed(expense, share, me, personId, side)) {
          changed = true;
          total += share.amountCents;
          count++;
          shares.add(
            ExpenseShare(
              personId: share.personId,
              amountCents: share.amountCents,
              paidAt: at,
              markedBy: me,
            ),
          );
        } else {
          shares.add(share);
        }
      }
      if (!changed) continue;
      final title = _titleOf(expense);
      if (title == null) {
        passes++;
      } else if (!titles.contains(title)) {
        titles.add(title);
      }
      put(withShares(expense, shares));
    }
    if (count == 0) throw const MoneyFailure(MoneyFailureKind.nothingToMark);
    final mark = PaidMark(
      scope: scope,
      personId: personId,
      side: side,
      paidAt: at,
      amountCents: total,
      shareCount: count,
      eventTitles: titles,
      passCount: passes,
    );
    marks.add(mark);
    return mark;
  }

  @override
  Future<void> undoPaid(PaidMark mark) async {
    groupsAsked.add(_asked(mark.scope));
    await _ready();
    final me = _me;
    var count = 0;
    for (final expense in _expenses.values.toList()) {
      if (!_inScope(expense, mark.scope)) continue;
      final shares = <ExpenseShare>[];
      for (final share in expense.shares) {
        final marked =
            share.paidAt == mark.paidAt &&
            share.markedBy == me &&
            switch (mark.side) {
              BalanceSide.youOwe =>
                expense.payerId == mark.personId && share.personId == me,
              BalanceSide.owedToYou =>
                expense.payerId == me && share.personId == mark.personId,
            };
        if (marked) count++;
        shares.add(
          marked
              ? ExpenseShare(
                  personId: share.personId,
                  amountCents: share.amountCents,
                  paidAt: null,
                  markedBy: null,
                )
              : share,
        );
      }
      put(withShares(expense, shares));
    }
    if (count == 0) throw const MoneyFailure(MoneyFailureKind.nothingToMark);
    undone.add(mark);
  }

  /// [e] with [shares] for its own.
  static Expense withShares(Expense e, List<ExpenseShare> shares) => Expense(
    id: e.id,
    kind: e.kind,
    eventId: _eventOf(e),
    eventTitle: _titleOf(e),
    passCharge: e.passCharge,
    payerId: e.payerId,
    amountCents: e.amountCents,
    note: e.note,
    createdAt: e.createdAt,
    shares: shares,
  );

  @override
  Future<void> nudge(String personId, MoneyScope scope) async {
    await _ready();
    final last = nudgedAt[personId];
    if (last != null && _now().toUtc().difference(last).inHours < 24) {
      throw const MoneyFailure(MoneyFailureKind.nudgeTooSoon);
    }
    final overview = await this.overview(scope);
    if ((overview.balanceWith(personId)?.owedToYouCents ?? 0) == 0) {
      throw const MoneyFailure(MoneyFailureKind.nothingToNudge);
    }
    nudged.add(personId);
    nudgedIn.add(_asked(scope));
    nudgedAt[personId] = _now().toUtc();
  }

  @override
  Future<PayLinks> payLinks(String personId, {String? eventId}) async {
    if (eventId != null) payLinksOnEvent.add(eventId);
    await _ready();
    return _payLinks[personId] ?? const PayLinks.none();
  }

  /// Every pay-links save, in order.
  final savedPayLinks = <PayLinks>[];

  @override
  Future<PayLinks> setPayLinks(PayLinks links) async {
    await _ready();
    _payLinks[_me] = links;
    savedPayLinks.add(links);
    return links;
  }

  @override
  Stream<void> changes() => _changes.stream;
}
