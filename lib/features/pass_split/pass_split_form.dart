import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/theme/theme.dart';
import '../crew/crew_group.dart';
import 'pass_shares.dart';
import 'pass_split_repository.dart';

/// How a send of the split ended.
sealed class PassSplitOutcome {
  const PassSplitOutcome();
}

/// It is split: as [amounts] in the cost [expenseId], or, with neither, by
/// a send before this one whose answer never came, or on another phone.
class PassSplitDone extends PassSplitOutcome {
  const PassSplitDone([this.expenseId, this.amounts = const {}]);

  final String? expenseId;
  final Map<String, int> amounts;
}

/// It didn't get through: [kind] says why. Everything stays as it was.
class PassSplitNotDone extends PassSplitOutcome {
  const PassSplitNotDone(this.kind);

  final PassSplitFailureKind kind;
}

/// Nothing was sent: it isn't ready, or a send is already running.
class PassSplitSkipped extends PassSplitOutcome {
  const PassSplitSkipped();
}

/// The split screen's state (V2PlusSplit and its states): everyone in the
/// group, who is in, what each pays, and the send.
///
/// The buyer paid, so they stay in. Everyone starts in, or only [startIn],
/// as a renewal starts with last time's people (Decided 33), or
/// [startAmounts], as a split being changed starts from its shares.
///
/// Even, anyone but the buyer is tapped out and in again ([toggle]). With
/// [listed], everyone in is on the list, where one amount is typed and the
/// rest even out ([type]); [makeEven] goes back.
class PassSplitForm extends ChangeNotifier {
  PassSplitForm({
    required this.chargeId,
    required this.totalCents,
    required this.buyerId,
    required List<CrewMember> members,
    Iterable<String>? startIn,
    Map<String, int>? startAmounts,
  }) : _members = _buyerFirst(members, buyerId),
       _changes = startAmounts != null {
    final here = {for (final member in _members) member.id};
    final amounts = startAmounts ?? const <String, int>{};
    final from = (startAmounts?.keys ?? startIn ?? here)
        .where((id) => id != buyerId && here.contains(id))
        .toSet();
    // With nobody of last time left, everyone starts in.
    final others = from.isEmpty ? here : from;
    _in = {buyerId, ...others};
    if (amounts.isNotEmpty && setEquals(amounts.keys.toSet(), _in)) {
      final shares = PassShares.of(
        {for (final id in _inOrder) id: amounts[id]!},
        totalCents: totalCents,
        payerId: buyerId,
      );
      if (!shares.isEven) _shares = shares;
    }
  }

  final String chargeId;

  /// What Apple charged, in whole cents.
  final int totalCents;
  final String buyerId;

  List<CrewMember> _members;
  late Set<String> _in;

  /// The shares on the list, or null while they are even tiles.
  PassShares? _shares;

  /// Whether there is a split to take back before the new one is made.
  bool _changes;
  bool _undone = false;
  bool _saving = false;
  bool _disposed = false;

  /// Everyone in the group, the buyer first.
  List<CrewMember> get members => _members;

  bool get saving => _saving;

  /// Whether the split this screen changes was taken back and no new one
  /// made: leaving now leaves the cost unsplit.
  bool get undone => _undone;

  bool isIn(String personId) => _in.contains(personId);

  /// How many are in, the buyer counted.
  int get count => _in.length;

  bool get someoneElseIn => _in.length > 1;

  /// Whether the list with amounts to type shows (V2PlusSplitUneven).
  bool get listed => _shares != null;

  /// Everyone's share now.
  PassShares get shares =>
      _shares ??
      PassShares.even(
        totalCents: totalCents,
        payerId: buyerId,
        people: _inOrder,
      );

  /// Whether it can be sent.
  bool get ready => someoneElseIn && shares.everyonePays;

  List<String> get _inOrder => [
    for (final member in _members)
      if (_in.contains(member.id)) member.id,
  ];

  /// Leaves [personId] out, or puts them back. The buyer stays in.
  void toggle(String personId) {
    if (_saving || listed || personId == buyerId) return;
    if (!_in.remove(personId)) _in.add(personId);
    notifyListeners();
  }

  /// Change the shares: the list, from the even shares.
  void changeShares() {
    if (_saving || listed || !someoneElseIn) return;
    _shares = shares;
    notifyListeners();
  }

  /// Make it even: the tiles again, everyone on the list in.
  void makeEven() {
    if (_saving || !listed) return;
    _shares = null;
    notifyListeners();
  }

  /// [cents] typed for [personId]; the rest even out.
  void type(String personId, int cents) {
    if (_saving || !listed) return;
    _shares = shares.type(personId, cents);
    notifyListeners();
  }

  /// The group has [members] now: whoever left is out of the split, and
  /// whoever joined is a tile that isn't in.
  void groupIsNow(List<CrewMember> members) {
    if (listEquals(_buyerFirst(members, buyerId), _members)) return;
    _members = _buyerFirst(members, buyerId);
    final here = {for (final member in _members) member.id, buyerId};
    if (!here.containsAll(_in)) {
      _in = _in.intersection(here);
      // The amounts typed were for those who were in: they start again.
      if (listed) {
        _shares = null;
        if (someoneElseIn) _shares = shares;
      }
    }
    notifyListeners();
  }

  /// Sends the split through [passes], taking the one it changes back
  /// first. Each call gives up after `LoadingTiming.giveUpAfter`, as
  /// `offline`. Sent again after half of it got through, only the rest is.
  Future<PassSplitOutcome> send(PassSplitRepository passes) async {
    if (_saving || !ready) return const PassSplitSkipped();
    _saving = true;
    notifyListeners();
    final amounts = shares.amounts;
    try {
      if (_changes) {
        await _takeBack(passes);
        _changes = false;
        _undone = true;
      }
      final expenseId = await passes
          .split(chargeId, amounts)
          .timeout(LoadingTiming.giveUpAfter);
      _undone = false;
      return PassSplitDone(expenseId, amounts);
    } on PassSplitFailure catch (failure) {
      if (failure.kind != PassSplitFailureKind.alreadySplit) {
        return PassSplitNotDone(failure.kind);
      }
      _undone = false;
      return const PassSplitDone();
    } on TimeoutException {
      return const PassSplitNotDone(PassSplitFailureKind.offline);
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _takeBack(PassSplitRepository passes) async {
    try {
      await passes.unsplit(chargeId).timeout(LoadingTiming.giveUpAfter);
    } on PassSplitFailure catch (failure) {
      // Taken back already, by a try whose answer never came.
      if (failure.kind != PassSplitFailureKind.notSplit) rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static List<CrewMember> _buyerFirst(
    List<CrewMember> members,
    String buyerId,
  ) => [
    for (final member in members)
      if (member.id == buyerId) member,
    for (final member in members)
      if (member.id != buyerId) member,
  ];
}
