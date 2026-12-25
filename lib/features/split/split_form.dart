import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show TextEditingController;

import '../../core/ids/id_maker.dart';
import '../../core/theme/theme.dart';
import '../money/even_split.dart';
import '../money/expense.dart';
import '../money/money_repository.dart';
import 'came_person.dart';

/// How a split's send ended.
sealed class SplitOutcome {
  const SplitOutcome();
}

/// The cost is added.
class SplitSent extends SplitOutcome {
  const SplitSent(this.expense);

  final Expense expense;
}

/// It didn't get through: [kind] says why. Everything typed stays.
class SplitNotSent extends SplitOutcome {
  const SplitNotSent(this.kind);

  final MoneyFailureKind kind;
}

/// Nothing was sent: it isn't ready, or a send is already running.
class SplitSkipped extends SplitOutcome {
  const SplitSkipped();
}

/// Split the cost's state (V2CostSplit): what it was for, the total in
/// cents, who came and who is left out, and its send.
///
/// The host ([payerId], the signed-in person) paid, so they stay in: their
/// tile can't be tapped out, and their share carries the leftover cents.
/// Anyone else is tapped out and in again. The shares are the server's
/// even split (`EvenSplit`), worked out again on each change.
///
/// It can be sent ([ready]) with a total, what it was for and someone in
/// besides the host, once every share is at least a cent, as `add_expense`
/// asks. Sending adds one cost through `MoneyRepository.addExpense`,
/// exactly as Add expense does (Decided 7).
class SplitForm extends ChangeNotifier {
  SplitForm({
    required this.eventId,
    required this.payerId,
    required List<CamePerson> came,
    int? amountCents,
    String? note,
  }) : came = _hostFirst(came, payerId),
       _cents = amountCents ?? 0,
       note = TextEditingController(text: note ?? '') {
    this.note.addListener(notifyListeners);
  }

  final String eventId;
  final String payerId;

  /// Everyone who came, the host first.
  final List<CamePerson> came;

  /// What it was for, as typed.
  final TextEditingController note;

  int _cents;
  final Set<String> _out = {};
  String? _newId;
  bool _saving = false;
  bool _disposed = false;

  /// The total in whole cents; 0 with none.
  int get cents => _cents;
  set cents(int value) {
    if (_cents == value) return;
    _cents = value;
    notifyListeners();
  }

  bool get saving => _saving;

  /// Whether [personId] is in the split.
  bool isIn(String personId) => !_out.contains(personId);

  /// Everyone in, the host first.
  List<String> get inIds => [
    for (final person in came)
      if (isIn(person.id)) person.id,
  ];

  /// How many are in, the host included.
  int get count => came.length - _out.length;

  /// The split of the total among those in.
  EvenSplit get split => EvenSplit(totalCents: _cents, count: count);

  /// [personId]'s share while they are in, or null when they are out.
  int? shareOf(String personId) {
    if (!isIn(personId)) return null;
    final split = this.split;
    return personId == payerId ? split.payerShare : split.each;
  }

  /// Whether anyone but the host is in.
  bool get someoneElseIn => came.any((p) => p.id != payerId && isIn(p.id));

  /// Whether it can be sent.
  bool get ready =>
      _cents > 0 &&
      note.text.trim().isNotEmpty &&
      someoneElseIn &&
      split.everyonePays;

  /// Taps [personId] out, or in again. The host stays in.
  void toggle(String personId) {
    if (_saving || personId == payerId) return;
    if (!_out.remove(personId)) _out.add(personId);
    notifyListeners();
  }

  /// Adds the cost through [money], with an id from [ids] kept for a send
  /// again. Gives up after `LoadingTiming.giveUpAfter`, as `offline`.
  Future<SplitOutcome> send(MoneyRepository money, IdMaker ids) async {
    if (_saving || !ready) return const SplitSkipped();
    _saving = true;
    notifyListeners();
    try {
      final expense = await money
          .addExpense(
            expenseId: _newId ??= ids.newId(),
            eventId: eventId,
            amountCents: _cents,
            note: note.text.trim(),
            people: inIds.toSet(),
          )
          .timeout(LoadingTiming.giveUpAfter);
      return SplitSent(expense);
    } on MoneyFailure catch (failure) {
      return SplitNotSent(failure.kind);
    } on TimeoutException {
      return const SplitNotSent(MoneyFailureKind.offline);
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    note.dispose();
    super.dispose();
  }

  /// [came] with the host first, as the offer already has them; a list
  /// passed in without the host gets them added, since they paid.
  static List<CamePerson> _hostFirst(List<CamePerson> came, String payerId) {
    final host = came.where((p) => p.id == payerId).firstOrNull;
    return [
      host ?? CamePerson(id: payerId, name: '', isHost: true),
      for (final person in came)
        if (person.id != payerId) person,
    ];
  }
}
