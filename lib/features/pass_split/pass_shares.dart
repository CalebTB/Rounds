import 'package:flutter/foundation.dart';

import '../money/even_split.dart';

/// How a pass's cost is shared out while it is being split (V2PlusSplit,
/// V2PlusSplitUneven): even, or with some amounts typed and the rest even.
///
/// Whatever is typed, the shares come to the total to the cent and nobody
/// has less than a cent. The leftover cents of what is shared evenly go to
/// the payer, or, once the payer's own amount is typed, a cent each to the
/// first of the others.
@immutable
class PassShares {
  const PassShares.even({
    required this.totalCents,
    required this.payerId,
    required this.people,
  }) : typed = const {};

  const PassShares._({
    required this.totalCents,
    required this.payerId,
    required this.people,
    required this.typed,
  });

  /// The shares [amounts] says, as an earlier split had them, so they can
  /// be changed: whoever's amount isn't the usual one counts as typed.
  factory PassShares.of(
    Map<String, int> amounts, {
    required int totalCents,
    required String payerId,
  }) {
    PassShares keeping(Map<String, int> typed) => PassShares._(
      totalCents: totalCents,
      payerId: payerId,
      people: List.unmodifiable(amounts.keys),
      typed: Map.unmodifiable(typed),
    );
    final counts = <int, int>{};
    for (final MapEntry(:key, :value) in amounts.entries) {
      if (key != payerId) counts[value] = (counts[value] ?? 0) + 1;
    }
    var usual = 0;
    for (final MapEntry(:key, :value) in counts.entries) {
      if (value > (counts[usual] ?? 0)) usual = key;
    }
    Map<String, int> but(bool Function(String id, int cents) rest) => {
      for (final MapEntry(:key, :value) in amounts.entries)
        if (!rest(key, value)) key: value,
    };
    for (final typed in [
      const <String, int>{},
      but((id, cents) => id == payerId || cents == usual),
      but((id, cents) => id != payerId && cents == usual),
    ]) {
      final shares = keeping(typed);
      if (mapEquals(shares.amounts, amounts)) return shares;
    }
    return keeping(but((id, _) => id == amounts.keys.first));
  }

  /// The whole cost, in cents.
  final int totalCents;
  final String payerId;

  /// Everyone in, in the order they are shown.
  final List<String> people;

  /// The amounts typed, by person, the first typed first. Never everyone's.
  final Map<String, int> typed;

  bool get isEven => typed.isEmpty;

  /// Whether everyone has at least a cent, as the server asks.
  bool get everyonePays =>
      people.isNotEmpty && amounts.values.every((cents) => cents >= 1);

  /// The most one person can have, a cent left for each of the others.
  int get maxCents => totalCents - (people.length - 1);

  /// Everyone's share, in their order.
  Map<String, int> get amounts {
    final rest = [
      for (final id in people)
        if (!typed.containsKey(id)) id,
    ];
    final split = EvenSplit(
      totalCents: totalCents - _sum(typed.values),
      count: rest.length,
    );
    final payerIsEven = rest.contains(payerId);
    int even(String id) {
      if (payerIsEven) return id == payerId ? split.payerShare : split.each;
      return split.each + (rest.indexOf(id) < split.leftover ? 1 : 0);
    }

    return {for (final id in people) id: typed[id] ?? even(id)};
  }

  /// With [cents] typed for [personId], and the rest evened out. The
  /// amounts typed longest ago give way, evening out too, when what is left
  /// can't give everyone else a cent, or nobody would be left to even out.
  /// Nothing typed gives the person an even share again.
  PassShares type(String personId, int cents) {
    final now = {...typed}..remove(personId);
    if (cents > 0) {
      now[personId] = cents.clamp(1, maxCents);
      bool fits() {
        final others = people.length - now.length;
        return others > 0 && totalCents - _sum(now.values) >= others;
      }

      while (now.length > 1 && !fits()) {
        now.remove(now.keys.first);
      }
    }
    return PassShares._(
      totalCents: totalCents,
      payerId: payerId,
      people: people,
      typed: Map.unmodifiable(now),
    );
  }

  static int _sum(Iterable<int> cents) =>
      cents.fold(0, (sum, each) => sum + each);

  @override
  bool operator ==(Object other) =>
      other is PassShares &&
      other.totalCents == totalCents &&
      other.payerId == payerId &&
      listEquals(other.people, people) &&
      mapEquals(other.typed, typed);

  @override
  int get hashCode => Object.hash(
    totalCents,
    payerId,
    Object.hashAll(people),
    Object.hashAllUnordered(
      typed.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );
}
