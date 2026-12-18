import 'package:flutter/foundation.dart';

import '../../../money/pay_links.dart';

/// A birthday plan's gift chip-in (`birthday_chip_ins`, bday-3): one gift,
/// a target, and who has chipped in. One per plan (Builds 1). Friends in
/// the plan read it; the birthday person never does (Builds 6). Rounds
/// never moves the money: friends pay the organiser through the
/// organiser's pay links and mark it paid.
@immutable
class ChipIn {
  const ChipIn({
    required this.id,
    required this.planId,
    required this.organiserId,
    required this.organiserName,
    required this.gift,
    required this.targetCents,
    required this.shares,
    required this.youOrganise,
    this.link,
    this.payLinks = const PayLinks.none(),
    this.yourCents,
  });

  final String id;

  /// The birthday plan it belongs to.
  final String planId;

  /// Whoever started it: friends pay them, and only they change or cancel
  /// it (Decided 6).
  final String organiserId;

  /// The organiser's first name: "Jordan's organising".
  final String organiserName;

  /// The gift: "Stand mixer".
  final String gift;

  /// Where the gift is, as typed, or null when there is none.
  final String? link;

  /// The target, in cents: "of $220". Always above zero (Decided 3).
  final int targetCents;

  /// Everyone who has marked their amount paid, first marked first: "Who's
  /// in · 5".
  final List<ChipInShare> shares;

  /// The organiser's pay links, for Chip in (Builds 4). None when they
  /// haven't added any (Decided 4).
  final PayLinks payLinks;

  /// Whether the signed-in person is the organiser.
  final bool youOrganise;

  /// What the signed-in person marked paid, in cents, or null when they
  /// haven't.
  final int? yourCents;

  /// What is in so far, in cents: only what is marked paid (Builds 4). It
  /// can go over the target (Decided 5).
  int get paidCents => shares.fold(0, (sum, share) => sum + share.amountCents);

  /// What is left to the target, in cents: "$80 to go". Zero once it is
  /// reached or passed.
  int get toGoCents => paidCents >= targetCents ? 0 : targetCents - paidCents;

  /// Whether anyone but the organiser has marked paid: the organiser can
  /// cancel only while nobody else has (Decided 6).
  bool get othersPaid => shares.any((share) => share.personId != organiserId);

  @override
  bool operator ==(Object other) =>
      other is ChipIn &&
      other.id == id &&
      other.planId == planId &&
      other.organiserId == organiserId &&
      other.organiserName == organiserName &&
      other.gift == gift &&
      other.link == link &&
      other.targetCents == targetCents &&
      listEquals(other.shares, shares) &&
      other.payLinks == payLinks &&
      other.youOrganise == youOrganise &&
      other.yourCents == yourCents;

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    organiserId,
    organiserName,
    gift,
    link,
    targetCents,
    Object.hashAll(shares),
    payLinks,
    youOrganise,
    yourCents,
  );
}

/// One person's part of a chip-in (`birthday_chip_in_shares`): the amount
/// they chose and marked paid (Builds 4).
@immutable
class ChipInShare {
  const ChipInShare({
    required this.personId,
    required this.name,
    required this.amountCents,
    required this.paidAt,
  });

  final String personId;

  /// Their first name, as Who's in lists it.
  final String name;

  /// What they marked paid, in cents. Always above zero.
  final int amountCents;

  /// When they first marked it paid.
  final DateTime paidAt;

  @override
  bool operator ==(Object other) =>
      other is ChipInShare &&
      other.personId == personId &&
      other.name == name &&
      other.amountCents == amountCents &&
      other.paidAt == paidAt;

  @override
  int get hashCode => Object.hash(personId, name, amountCents, paidAt);
}
