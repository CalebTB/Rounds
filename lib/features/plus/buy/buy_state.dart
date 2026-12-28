import 'package:flutter/foundation.dart';

import '../pass/group_pass.dart';
import '../store/plus_product.dart';

/// Which of its boards the Buy screen shows.
enum BuyPhase {
  /// The plans and the button (V2PlusBuy).
  selling,

  /// From the tap until Rounds+ is on (V2PlusBuying).
  paying,

  /// Paid, and not on ten seconds later (V2PlusBuySlow).
  slow,

  /// A child's purchase waits for a parent (V2PlusBuyPending).
  waiting,

  /// The group has it already (V2PlusTaken).
  taken,

  /// This phone can't buy (V2PlusDroidBuy).
  onlyIphone,

  /// It is on, and this person bought it (V2PlusThanks).
  thanks,
}

/// Where asking for the two prices stands.
enum BuyPrices { asking, here, unreachable, refused }

/// The one line over the plans.
enum BuyLine {
  /// "That didn't go through. You weren't charged." (V2PlusBuyFailed)
  failed,

  /// "No Rounds+ found on this Apple account." (V2PlusRestoreNone)
  noneFound,

  /// "Couldn't reach the App Store." (Decided 15)
  noStore,
}

/// What the Buy screen shows.
@immutable
class BuyState {
  const BuyState({
    required this.phase,
    this.prices = BuyPrices.asking,
    this.products = (yearly: null, monthly: null),
    this.plan = PassPlan.yearly,
    this.line,
    this.pass,
    this.restoring = false,
    this.restored = false,
  });

  final BuyPhase phase;
  final BuyPrices prices;

  /// What Apple sells for this group.
  final PlusProducts products;

  /// The plan picked: yearly, until the person picks.
  final PassPlan plan;
  final BuyLine? line;

  /// The group's pass once it is on, for who has it. Null when it couldn't
  /// be read.
  final GroupPass? pass;

  /// Apple is being asked what this account has paid for.
  final bool restoring;

  /// Restore turned it on: the screen closes.
  final bool restored;

  /// The product of the plan picked.
  PlusProduct? get picked => productOf(plan);

  PlusProduct? productOf(PassPlan plan) => switch (plan) {
    PassPlan.yearly => products.yearly,
    PassPlan.monthly => products.monthly,
  };

  /// What a year of yearly saves over twelve months of monthly, in whole
  /// percent, rounded down (Decided 14). Null when it saves nothing, or
  /// there is only one of the two.
  int? get saves {
    final year = products.yearly?.amount;
    final month = products.monthly?.amount;
    if (year == null || month == null || month <= 0) return null;
    final share = 1 - year / (month * DateTime.monthsPerYear);
    final percent = (share * 100).floor();
    return percent > 0 ? percent : null;
  }

  /// The same with what is given changed. [line] is always what is given,
  /// so every change of state clears a line that isn't said again.
  BuyState change({
    BuyPhase? phase,
    BuyPrices? prices,
    PlusProducts? products,
    PassPlan? plan,
    BuyLine? line,
    GroupPass? pass,
    bool? restoring,
    bool? restored,
  }) => BuyState(
    phase: phase ?? this.phase,
    prices: prices ?? this.prices,
    products: products ?? this.products,
    plan: plan ?? this.plan,
    line: line,
    pass: pass ?? this.pass,
    restoring: restoring ?? this.restoring,
    restored: restored ?? this.restored,
  );

  @override
  bool operator ==(Object other) =>
      other is BuyState &&
      other.phase == phase &&
      other.prices == prices &&
      other.products == products &&
      other.plan == plan &&
      other.line == line &&
      other.pass == pass &&
      other.restoring == restoring &&
      other.restored == restored;

  @override
  int get hashCode => Object.hash(
    phase,
    prices,
    products,
    plan,
    line,
    pass,
    restoring,
    restored,
  );
}
