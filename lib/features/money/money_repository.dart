import 'balance.dart';
import 'expense.dart';
import 'balance_side.dart';
import 'money_scope.dart';
import 'paid_mark.dart';
import 'pay_links.dart';

export 'money_failure.dart';

/// Costs, shares, pay links and balance nudges (Sprint 10). Only this
/// knows `expenses`, `expense_shares`, the pay-link columns and the money
/// server functions.
///
/// The access rules do the hiding: a person reads only their groups'
/// costs, and loses them when they leave. Balances, settling up and nudges
/// are per group (Sprint 16): each takes the selected group's id, and a
/// group the caller isn't in throws notMember. Inside a one-off (Sprint
/// 17) they are for that event alone ([MoneyScope.event]), and an event
/// the caller doesn't reach throws notFound.
///
/// Every method throws a `MoneyFailure` when it doesn't work, told apart by
/// the server's SQLSTATE alone; no answer at all is `offline`.
abstract interface class MoneyRepository {
  /// The Money tab and Home's Balances: every balance in [scope] and its
  /// costs the signed-in person is in.
  Future<MoneyOverview> overview(MoneyScope scope);

  /// The unpaid shares between the signed-in person and [personId], both
  /// ways, in [scope], newest cost first: Settle up and Owed to you.
  Future<List<BalanceItem>> balanceItems(String personId, MoneyScope scope);

  /// One cost, with everyone's share.
  ///
  /// Throws notFound when it was deleted or isn't the caller's to see.
  Future<Expense> expense(String expenseId);

  /// Every cost on the event, newest first: the event page's Costs card.
  Future<List<Expense>> eventCosts(String eventId);

  /// Adds a cost the signed-in person paid. [expenseId] is the phone's own
  /// (`IdMaker`); [people] are everyone who is in, the payer included when
  /// they are. Everyone else in is told at once.
  ///
  /// Throws notFound, cancelled, polling or refused.
  Future<Expense> addExpense({
    required String expenseId,
    required String eventId,
    required int amountCents,
    required String note,
    required Set<String> people,
  });

  /// Changes a cost: only its payer, only while nobody else has paid.
  /// Shares are worked out again; nobody is told.
  ///
  /// Throws notFound, notPayer, alreadyPaid, cancelled, polling or refused.
  Future<Expense> changeExpense({
    required String expenseId,
    required String eventId,
    required int amountCents,
    required String note,
    required Set<String> people,
  });

  /// Deletes a cost: only its payer, only while nobody else has paid.
  ///
  /// Throws notFound, notPayer or alreadyPaid.
  Future<void> deleteExpense(String expenseId);

  /// Marks paid every unpaid share on [side] between the signed-in person
  /// and [personId], across every event in [scope]. The other person is
  /// told.
  ///
  /// Throws nothingToMark when nothing is unpaid on that side.
  Future<PaidMark> markPaid(
    String personId,
    BalanceSide side,
    MoneyScope scope,
  );

  /// Puts back exactly the shares [mark] marked, and takes back its bell
  /// row, in the scope it was marked in. Nothing more is sent.
  ///
  /// Throws nothingToMark when they changed since.
  Future<void> undoPaid(PaidMark mark);

  /// Nudges [personId] about what they owe the signed-in person in
  /// [scope]: one push, once in 24 hours (`Balance.nudgedAt` says when
  /// the last went).
  ///
  /// Throws nudgeTooSoon or nothingToNudge.
  Future<void> nudge(String personId, MoneyScope scope);

  /// [personId]'s pay links: the signed-in person's own, or a group-mate's.
  /// With [eventId], someone on that one-off (Sprint 17), read through the
  /// people on it, who may share no group with the signed-in person.
  Future<PayLinks> payLinks(String personId, {String? eventId});

  /// Saves the signed-in person's pay links, and returns them as saved. A
  /// null clears one.
  ///
  /// Throws refused for a link too long or with characters that can't be
  /// shown.
  Future<PayLinks> setPayLinks(PayLinks links);

  /// Fires when a cost or a share the caller can see may have changed, and
  /// each time it joins. A change carries nothing: read again. Costs carry
  /// no group column, so it hears every group the caller is in; another
  /// group's change only reads this one again. It never
  /// fails. Listen inside `WhileShown`.
  Stream<void> changes();
}
