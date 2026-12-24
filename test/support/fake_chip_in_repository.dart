import 'dart:async';

import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';
import 'package:rounds/features/money/pay_links.dart';

import 'fake_birthday_repository.dart';

/// Jordan's pay links on the chip-in boards (V2BdayChipInPay): Venmo, Cash
/// App and Zelle.
const jordanPayLinks = PayLinks(
  venmo: 'jordan-k',
  cashApp: 'jordank',
  zelle: 'jordan@example.com',
);

/// The chip-in's id on the boards.
const priyaChipInId = 'b1a0c0de-0000-4000-8000-00000000b0c1';

/// Priya's gift chip-in as the boards draw it (V2BdayChipIn, V2BdayPlan):
/// Jordan organising a stand mixer, $140 of $220 in from five people.
/// Caleb, the boards' "You", hasn't chipped in.
ChipIn priyaChipIn({
  String me = BdayPeople.caleb,
  List<ChipInShare>? shares,
  int targetCents = 22000,
  String? link = 'https://example.com/stand-mixer',
}) {
  final all = shares ?? priyaChipInShares;
  final mine = all.where((share) => share.personId == me).firstOrNull;
  return ChipIn(
    id: priyaChipInId,
    planId: BdayPeople.priyaPlan,
    organiserId: BdayPeople.jordan,
    organiserName: 'Jordan',
    gift: 'Stand mixer',
    link: link,
    targetCents: targetCents,
    payLinks: jordanPayLinks,
    shares: all,
    youOrganise: me == BdayPeople.jordan,
    yourCents: mine?.amountCents,
  );
}

ChipInShare _share(String person, int cents, int dayOfDec, int hour) =>
    ChipInShare(
      personId: person,
      name: BdayPeople.names[person]!,
      amountCents: cents,
      paidAt: centralMidnight(
        CalendarDay(2026, 12, dayOfDec),
      ).add(Duration(hours: hour)),
    );

/// Who's in on the boards, first marked first: Jordan $40, Sam $30,
/// Marcus $30, Dana $20, Tess $20.
final priyaChipInShares = [
  _share(BdayPeople.jordan, 4000, 2, 10),
  _share(BdayPeople.sam, 3000, 2, 12),
  _share(BdayPeople.marcus, 3000, 3, 19),
  _share(BdayPeople.dana, 2000, 4, 9),
  _share(BdayPeople.tess, 2000, 5, 21),
];

/// A birthday plan's gift chip-in on a fake (bday-3, Part A), for Part B's
/// and Part C's tests. Empty by default; [FakeChipInRepository.priya]
/// holds the boards' case. It keeps the server's rules: one chip-in per
/// plan, only the organiser changes or cancels, a cancel only while nobody
/// else has marked paid, and the limits of Decided 3.
class FakeChipInRepository implements ChipInRepository {
  FakeChipInRepository({
    String? Function()? caller,
    DateTime Function()? now,
    this.giftMaxLength = 60,
    this.linkMaxLength = 2000,
    this.amountMaxCents = 1000000,
    this.names = BdayPeople.names,
    this.payLinksOf = const {BdayPeople.jordan: jordanPayLinks},
  }) : _caller = caller ?? (() => BdayPeople.caleb),
       _now = now ?? DateTime.now;

  /// The boards' case: Priya's plan has Jordan's chip-in, five in.
  factory FakeChipInRepository.priya({
    String? Function()? caller,
    DateTime Function()? now,
  }) {
    final fake = FakeChipInRepository(caller: caller, now: now);
    fake.chipIns[BdayPeople.priyaPlan] = priyaChipIn();
    return fake;
  }

  final String? Function() _caller;
  final DateTime Function() _now;

  /// The limits, as `app_config` has them (`fakeEventLimits.title`,
  /// `fakeSantaLimits.linkUrl`, `fakeMoneyLimits`): `event_title_max_length`,
  /// `wish_link_url_max_length` and `expense_amount_max_cents`.
  final int giftMaxLength;
  final int linkMaxLength;
  final int amountMaxCents;

  /// Each person's first name, and pay links, by id.
  final Map<String, String> names;
  final Map<String, PayLinks> payLinksOf;

  String get _me => _caller() ?? BdayPeople.caleb;

  /// Each plan's chip-in, by the plan's id. Stored as the organiser sees
  /// it; [forPlan] reads it again for whoever is signed in.
  final chipIns = <String, ChipIn>{};

  /// The plans the signed-in person can't see: their own, or one they're
  /// not in. [forPlan] and [start] throw notFound for these.
  final hidden = <String>{};

  /// Every write, in order: `start`, `chipIn`, `undo`, `change`, `cancel`
  /// with what it was given.
  final calls = <String>[];

  /// Every read.
  int reads = 0;

  /// When set, each write fails with it.
  ChipInFailure? failure;

  /// When set, each read fails with it.
  ChipInFailure? readFailure;

  /// When set, each write waits for it before answering.
  Completer<void>? hold;

  @override
  Future<ChipIn?> forPlan(String planId) async {
    reads++;
    final problem = readFailure;
    if (problem != null) throw problem;
    if (hidden.contains(planId)) {
      throw const ChipInFailure(ChipInProblem.notFound);
    }
    final chipIn = chipIns[planId];
    return chipIn == null ? null : _asMe(chipIn);
  }

  @override
  Future<void> start(
    String planId, {
    required String gift,
    String? link,
    required int targetCents,
  }) async {
    await _write('start $planId $gift ${link ?? ''} $targetCents');
    if (hidden.contains(planId)) {
      throw const ChipInFailure(ChipInProblem.notFound);
    }
    if (chipIns.containsKey(planId)) {
      throw const ChipInFailure(ChipInProblem.started);
    }
    final (trimmedGift, trimmedLink) = _checked(gift, link, targetCents);
    chipIns[planId] = ChipIn(
      id: 'chip-in-$planId',
      planId: planId,
      organiserId: _me,
      organiserName: names[_me] ?? 'You',
      gift: trimmedGift,
      link: trimmedLink,
      targetCents: targetCents,
      payLinks: payLinksOf[_me] ?? const PayLinks.none(),
      shares: const [],
      youOrganise: true,
    );
  }

  @override
  Future<void> chipIn(String chipInId, int amountCents) async {
    await _write('chipIn $chipInId $amountCents');
    final (planId, chipIn) = _find(chipInId);
    if (amountCents <= 0 || amountCents > amountMaxCents) {
      throw const ChipInFailure(ChipInProblem.refused);
    }
    final shares = [...chipIn.shares];
    final at = shares.indexWhere((share) => share.personId == _me);
    final share = ChipInShare(
      personId: _me,
      name: names[_me] ?? 'You',
      amountCents: amountCents,
      paidAt: at < 0 ? _now() : shares[at].paidAt,
    );
    if (at < 0) {
      shares.add(share);
    } else {
      shares[at] = share;
    }
    chipIns[planId] = _with(chipIn, shares: shares);
  }

  @override
  Future<void> undo(String chipInId) async {
    await _write('undo $chipInId');
    final (planId, chipIn) = _find(chipInId);
    chipIns[planId] = _with(
      chipIn,
      shares: [
        for (final share in chipIn.shares)
          if (share.personId != _me) share,
      ],
    );
  }

  @override
  Future<void> change(
    String chipInId, {
    required String gift,
    String? link,
    required int targetCents,
  }) async {
    await _write('change $chipInId $gift ${link ?? ''} $targetCents');
    final (planId, chipIn) = _find(chipInId);
    if (chipIn.organiserId != _me) {
      throw const ChipInFailure(ChipInProblem.notOrganiser);
    }
    final (trimmedGift, trimmedLink) = _checked(gift, link, targetCents);
    chipIns[planId] = ChipIn(
      id: chipIn.id,
      planId: chipIn.planId,
      organiserId: chipIn.organiserId,
      organiserName: chipIn.organiserName,
      gift: trimmedGift,
      link: trimmedLink,
      targetCents: targetCents,
      payLinks: chipIn.payLinks,
      shares: chipIn.shares,
      youOrganise: chipIn.youOrganise,
    );
  }

  @override
  Future<void> cancel(String chipInId) async {
    await _write('cancel $chipInId');
    final (planId, chipIn) = _find(chipInId);
    if (chipIn.organiserId != _me) {
      throw const ChipInFailure(ChipInProblem.notOrganiser);
    }
    if (chipIn.othersPaid) {
      throw const ChipInFailure(ChipInProblem.othersPaid);
    }
    chipIns.remove(planId);
  }

  Future<void> _write(String call) async {
    calls.add(call);
    await hold?.future;
    final problem = failure;
    if (problem != null) throw problem;
  }

  (String, ChipIn) _find(String chipInId) {
    for (final MapEntry(key: planId, value: chipIn) in chipIns.entries) {
      if (chipIn.id == chipInId && !hidden.contains(planId)) {
        return (planId, chipIn);
      }
    }
    throw const ChipInFailure(ChipInProblem.notFound);
  }

  /// The gift and link trimmed, an empty link as none; refused as the
  /// server refuses them (Decided 3).
  (String, String?) _checked(String gift, String? link, int targetCents) {
    final trimmedGift = gift.trim();
    final trimmedLink = link?.trim();
    if (trimmedGift.isEmpty ||
        trimmedGift.runes.length > giftMaxLength ||
        (trimmedLink != null && trimmedLink.runes.length > linkMaxLength) ||
        targetCents <= 0 ||
        targetCents > amountMaxCents) {
      throw const ChipInFailure(ChipInProblem.refused);
    }
    return (
      trimmedGift,
      trimmedLink == null || trimmedLink.isEmpty ? null : trimmedLink,
    );
  }

  ChipIn _with(ChipIn chipIn, {required List<ChipInShare> shares}) => ChipIn(
    id: chipIn.id,
    planId: chipIn.planId,
    organiserId: chipIn.organiserId,
    organiserName: chipIn.organiserName,
    gift: chipIn.gift,
    link: chipIn.link,
    targetCents: chipIn.targetCents,
    payLinks: chipIn.payLinks,
    shares: shares,
    youOrganise: chipIn.youOrganise,
  );

  /// [chipIn] as the signed-in person reads it: whether they organise it,
  /// and what they marked paid.
  ChipIn _asMe(ChipIn chipIn) => ChipIn(
    id: chipIn.id,
    planId: chipIn.planId,
    organiserId: chipIn.organiserId,
    organiserName: chipIn.organiserName,
    gift: chipIn.gift,
    link: chipIn.link,
    targetCents: chipIn.targetCents,
    payLinks: chipIn.payLinks,
    shares: chipIn.shares,
    youOrganise: chipIn.organiserId == _me,
    yourCents: chipIn.shares
        .where((share) => share.personId == _me)
        .firstOrNull
        ?.amountCents,
  );
}
