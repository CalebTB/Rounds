import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show TextEditingController;

import '../../core/ids/id_maker.dart';
import '../../core/theme/theme.dart';
import '../money/expense.dart';
import '../money/money_repository.dart';
import 'expense_amount.dart';
import 'expense_event_choice.dart';
import 'split_person.dart';

/// How a send of the form ended.
sealed class ExpenseSendOutcome {
  const ExpenseSendOutcome();
}

/// The cost is added or changed.
class ExpenseSent extends ExpenseSendOutcome {
  const ExpenseSent(this.expense);

  final Expense expense;
}

/// It didn't get through: [kind] says why. Everything typed stays.
class ExpenseNotSent extends ExpenseSendOutcome {
  const ExpenseNotSent(this.kind);

  final MoneyFailureKind kind;
}

/// Nothing was sent: the form isn't ready, or a send is already running.
class ExpenseSendSkipped extends ExpenseSendOutcome {
  const ExpenseSendSkipped();
}

/// Add expense's form (MvpExpenseNew, Motion 16): the amount as typed, what
/// it was for, the event, and who is in, and its send. The same form,
/// filled in from a cost ([ExpenseForm.changing]), changes it.
///
/// Whoever adds a cost paid it: [payerId], the signed-in person. Picking
/// an event picks the members going and the payer; anyone can be tapped
/// out or in after that. Add needs an amount, what it was for and an
/// event ([complete]), and someone in besides the payer ([ready]), whom
/// the server needs too.
class ExpenseForm extends ChangeNotifier {
  /// An empty form, or one filled in with [event] when opened from it.
  ExpenseForm({
    required this.payerId,
    required List<SplitPerson> people,
    ExpenseEventChoice? event,
  }) : _people = people,
       expenseId = null {
    _listen();
    if (event != null) pickEvent(event);
  }

  /// [expense]'s amount, what it was for, its event and who is in.
  ExpenseForm.changing(
    Expense expense, {
    required List<SplitPerson> people,
    required ExpenseEventChoice event,
  }) : payerId = expense.payerId,
       _people = people,
       expenseId = expense.id,
       _event = event,
       _picked = {for (final share in expense.shares) share.personId} {
    amount.text = ExpenseAmount.typedOf(expense.amountCents);
    note.text = expense.note;
    _listen();
  }

  final String payerId;

  /// The cost being changed, or null while adding one.
  final String? expenseId;

  final amount = TextEditingController();
  final note = TextEditingController();

  List<SplitPerson> _people;
  ExpenseEventChoice? _event;
  Set<String> _picked = {};
  bool _saving = false;
  bool _disposed = false;

  /// The id a new cost is sent with, kept across retries so a retry after
  /// an answer that was lost is the same cost (`add_expense`).
  String? _newId;

  void _listen() {
    amount.addListener(notifyListeners);
    note.addListener(notifyListeners);
  }

  bool get isNew => expenseId == null;

  /// Everyone who can be in, as tiles.
  List<SplitPerson> get people => _people;

  /// Who can be in changed, as the group's members do while it is open.
  /// Anyone who is gone is no longer picked.
  set people(List<SplitPerson> value) {
    if (listEquals(value, _people)) return;
    _people = value;
    _picked = {
      for (final id in _picked)
        if (value.any((person) => person.id == id)) id,
    };
    notifyListeners();
  }

  ExpenseEventChoice? get event => _event;
  Set<String> get picked => Set.unmodifiable(_picked);
  bool get saving => _saving;

  /// The amount in whole cents.
  int get cents => ExpenseAmount.centsOf(amount.text);

  /// How many are in.
  int get count => _picked.length;

  /// What each person in owes: the amount split evenly, rounded down. A
  /// leftover cent stays with the payer.
  int get eachCents => count == 0 ? 0 : cents ~/ count;

  /// Whether the amount, what it was for and the event are there.
  bool get complete =>
      cents > 0 && note.text.trim().isNotEmpty && _event != null;

  /// Whether anyone but the payer is in.
  bool get someoneElseIn => _picked.any((id) => id != payerId);

  /// Whether it can be sent.
  bool get ready => complete && someoneElseIn;

  /// Puts the cost on [choice], with its members going and the payer in.
  void pickEvent(ExpenseEventChoice choice) {
    final known = {for (final person in _people) person.id};
    _event = choice;
    _picked = {
      if (known.contains(payerId)) payerId,
      for (final id in choice.goingIds)
        if (known.contains(id)) id,
    };
    notifyListeners();
  }

  /// Taps [personId] in or out.
  void toggle(String personId) {
    if (_saving) return;
    if (!_picked.remove(personId)) _picked.add(personId);
    notifyListeners();
  }

  /// Sends the cost through [money]: adds it with an id from [ids], or
  /// changes the one it was filled in from. Gives up after
  /// `LoadingTiming.giveUpAfter`, as `offline`.
  Future<ExpenseSendOutcome> send(MoneyRepository money, IdMaker ids) async {
    final event = _event;
    if (_saving || !ready || event == null) return const ExpenseSendSkipped();
    _saving = true;
    notifyListeners();
    try {
      final changing = expenseId;
      final sending = changing == null
          ? money.addExpense(
              expenseId: _newId ??= ids.newId(),
              eventId: event.id,
              amountCents: cents,
              note: note.text.trim(),
              people: picked,
            )
          : money.changeExpense(
              expenseId: changing,
              eventId: event.id,
              amountCents: cents,
              note: note.text.trim(),
              people: picked,
            );
      return ExpenseSent(await sending.timeout(LoadingTiming.giveUpAfter));
    } on MoneyFailure catch (failure) {
      return ExpenseNotSent(failure.kind);
    } on TimeoutException {
      return const ExpenseNotSent(MoneyFailureKind.offline);
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    amount.dispose();
    note.dispose();
    super.dispose();
  }
}
