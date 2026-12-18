import 'chip_in_models.dart';

export 'chip_in_failure.dart';
export 'chip_in_models.dart';

/// A birthday plan's gift chip-in (bday-3). Only this knows
/// `birthday_chip_ins`, `birthday_chip_in_shares` and their server
/// functions. Only active members of the plan's group read or chip in, and
/// only while the plan is open, through its 7 days after (Decided 9); the
/// birthday person never can (Builds 6). Nothing here touches expenses,
/// balances or the Money tab.
///
/// Amounts are whole cents. Every method throws a `ChipInFailure` when it
/// doesn't work.
abstract interface class ChipInRepository {
  /// [planId]'s chip-in, or null when nobody has started one yet ("Start a
  /// chip-in", Builds 1).
  ///
  /// Throws notFound when the caller can't see the plan.
  Future<ChipIn?> forPlan(String planId);

  /// Starts [planId]'s chip-in, with the signed-in person as its organiser
  /// (Builds 2). [gift] and [link] are trimmed; an empty [link] is none.
  ///
  /// Throws started when the plan already has one (Done when 1), and
  /// refused for an empty or too-long gift or link, or a target that isn't
  /// above zero or is over the limit (Decided 3).
  Future<void> start(
    String planId, {
    required String gift,
    String? link,
    required int targetCents,
  });

  /// Marks [amountCents] paid as the signed-in person's part of
  /// [chipInId], or changes the amount they marked (Builds 4, 5).
  ///
  /// Throws refused for an amount that isn't above zero or is over the
  /// limit.
  Future<void> chipIn(String chipInId, int amountCents);

  /// Takes back the signed-in person's part of [chipInId]. Nothing happens
  /// when they had none.
  Future<void> undo(String chipInId);

  /// Changes [chipInId]'s gift, link and target, any time in the plan
  /// (Decided 6). An empty [link] removes it.
  ///
  /// Throws notOrganiser for anyone but the organiser, and refused as
  /// [start] does.
  Future<void> change(
    String chipInId, {
    required String gift,
    String? link,
    required int targetCents,
  });

  /// Cancels [chipInId], so the plan reads "Start a chip-in" again
  /// (Decided 6).
  ///
  /// Throws notOrganiser for anyone but the organiser, and othersPaid once
  /// anyone else has marked paid.
  Future<void> cancel(String chipInId);
}
