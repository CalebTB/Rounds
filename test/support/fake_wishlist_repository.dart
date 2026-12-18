import 'dart:async';

import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';
import 'package:rounds/features/santa/models/wish_text.dart';

import 'fake_birthday_repository.dart';

/// The boards' wishes (V2BdayWish, V2BdayWishMine, bday-2), by id.
abstract final class BdayWishes {
  static const standMixer = 'b1a0c0de-0000-4000-8000-00000000b0c1';
  static const trailShoes = 'b1a0c0de-0000-4000-8000-00000000b0c2';
  static const cookbook = 'b1a0c0de-0000-4000-8000-00000000b0c3';
  static const filmCamera = 'b1a0c0de-0000-4000-8000-00000000b0c4';
  static const plantPot = 'b1a0c0de-0000-4000-8000-00000000b0c5';

  static const woolSocks = 'b1a0c0de-0000-4000-8000-00000000b0d1';
  static const cardGame = 'b1a0c0de-0000-4000-8000-00000000b0d2';
  static const grillSet = 'b1a0c0de-0000-4000-8000-00000000b0d3';
}

Wish _wish(String id, String name, String path) =>
    Wish(id: id, url: 'https://example.com/$path', name: name);

/// Priya's wishlist, in her order (V2BdayWish).
final priyaWishes = [
  _wish(BdayWishes.standMixer, 'Stand mixer', 'stand-mixer'),
  _wish(BdayWishes.trailShoes, 'Trail shoes', 'trail-shoes'),
  _wish(BdayWishes.cookbook, 'Cookbook', 'cookbook'),
  _wish(BdayWishes.filmCamera, 'Film camera', 'film-camera'),
  _wish(BdayWishes.plantPot, 'Plant pot', 'plant-pot'),
];

/// Caleb's own wishlist (V2BdayWishMine).
final calebWishes = [
  _wish(BdayWishes.woolSocks, 'Wool socks', 'wool-socks'),
  _wish(BdayWishes.cardGame, 'Card game', 'card-game'),
  _wish(BdayWishes.grillSet, 'Grill set', 'grill-set'),
];

/// Wishlists and claims on fakes (bday-2, Part A), for every part's tests.
/// Empty by default; [FakeWishlistRepository.boards] holds the boards'
/// case. Each plan's birthday person is set in [planPeople]; whether the
/// caller may see a plan is only "not their own, and known here": the
/// server's group and window rules are Part A's database tests.
class FakeWishlistRepository implements WishlistRepository {
  /// The limits default to `app_config`'s: Secret Santa's wish link limits
  /// (Decided 3).
  FakeWishlistRepository({
    String? Function()? caller,
    this.maxCount = 10,
    this.nameMaxLength = 60,
    this.urlMaxLength = 2000,
  }) : _caller = caller ?? (() => BdayPeople.caleb);

  /// The boards' case (V2BdayWish, V2BdayWishMine): Priya's five wishes on
  /// her plan in The Usuals, the Cookbook taken by Marcus and the Film
  /// camera by Caleb (the Stand mixer is open here: [withChipIn] makes it
  /// the group's chip-in, as the board draws it); and Caleb's own three.
  factory FakeWishlistRepository.boards({String? Function()? caller}) {
    final fake = FakeWishlistRepository(caller: caller);
    fake.lists[BdayPeople.priya] = [...priyaWishes];
    fake.lists[BdayPeople.caleb] = [...calebWishes];
    fake.planPeople[BdayPeople.priyaPlan] = BdayPeople.priya;
    fake.claims[(BdayPeople.priyaPlan, BdayWishes.cookbook)] =
        BdayPeople.marcus;
    fake.claims[(BdayPeople.priyaPlan, BdayWishes.filmCamera)] =
        BdayPeople.caleb;
    return fake;
  }

  /// [FakeWishlistRepository.boards] with the Stand mixer as the group's
  /// chip-in on Priya's plan, as V2BdayWish draws it (bday-3, Part C): the
  /// chip-in's link typed as people do, without https or www.
  factory FakeWishlistRepository.withChipIn({String? Function()? caller}) =>
      FakeWishlistRepository.boards(caller: caller)
        ..chipInLinks[BdayPeople.priyaPlan] = 'example.com/stand-mixer';

  final String? Function() _caller;
  final int maxCount;
  final int nameMaxLength;
  final int urlMaxLength;

  String get _me => _caller() ?? BdayPeople.caleb;

  /// Each person's list, in their order.
  final lists = <String, List<Wish>>{};

  /// Each plan's birthday person.
  final planPeople = <String, String>{};

  /// Who claimed each wish in each plan.
  final claims = <(String planId, String wishId), String>{};

  /// Each plan's gift chip-in's link, when it has one (bday-3, Part C): a
  /// wish whose link matches it reads [WishState.chipIn] and can't be
  /// claimed, as `plan_wishlist` and `claim_wish` do.
  final chipInLinks = <String, String>{};

  /// Every write, in order: `add`, `change`, `remove`, `claim`, `unclaim`.
  final writes = <String>[];

  /// Every read.
  int reads = 0;

  /// When set, each write fails with it.
  WishlistFailure? failure;

  /// When set, each read fails with it.
  WishlistFailure? readFailure;

  /// When set, each write waits for it before answering.
  Completer<void>? hold;

  int _made = 0;

  Future<void> _read() async {
    reads++;
    final problem = readFailure;
    if (problem != null) throw problem;
  }

  Future<void> _write(String what) async {
    writes.add(what);
    await hold?.future;
    final problem = failure;
    if (problem != null) throw problem;
  }

  @override
  Future<List<Wish>> mine() async {
    await _read();
    return [...?lists[_me]];
  }

  @override
  Future<Wish> add({required String url, String? name}) async {
    await _write('add');
    final list = lists.putIfAbsent(_me, () => []);
    _check(url, name);
    if (list.length >= maxCount) {
      throw const WishlistFailure(WishlistProblem.refused);
    }
    final wish = Wish(id: 'wish-${++_made}', url: url, name: name);
    list.add(wish);
    return wish;
  }

  @override
  Future<Wish> change(
    String wishId, {
    required String url,
    String? name,
  }) async {
    await _write('change');
    final list = lists[_me] ?? const [];
    final at = list.indexWhere((wish) => wish.id == wishId);
    if (at < 0) throw const WishlistFailure(WishlistProblem.wishNotFound);
    _check(url, name);
    return list[at] = Wish(id: wishId, url: url, name: name);
  }

  @override
  Future<void> remove(String wishId) async {
    await _write('remove');
    final list = lists[_me];
    if (list == null || !list.any((wish) => wish.id == wishId)) return;
    list.removeWhere((wish) => wish.id == wishId);
    claims.removeWhere((key, _) => key.$2 == wishId);
  }

  @override
  Future<List<PlanWish>> forPlan(String planId) async {
    await _read();
    final person = _person(planId);
    return [
      for (final wish in lists[person] ?? const <Wish>[])
        PlanWish(wish: wish, state: _stateOf(planId, wish)),
    ];
  }

  @override
  Future<void> claim(String planId, String wishId) async {
    await _write('claim');
    final person = _person(planId);
    final wish = (lists[person] ?? const <Wish>[])
        .where((wish) => wish.id == wishId)
        .firstOrNull;
    if (wish == null) {
      throw const WishlistFailure(WishlistProblem.wishNotFound);
    }
    if (_isChipIn(planId, wish)) {
      throw const WishlistFailure(WishlistProblem.taken);
    }
    final holder = claims[(planId, wishId)];
    if (holder != null && holder != _me) {
      throw const WishlistFailure(WishlistProblem.taken);
    }
    claims[(planId, wishId)] = _me;
  }

  @override
  Future<void> unclaim(String planId, String wishId) async {
    await _write('unclaim');
    _person(planId);
    if (claims[(planId, wishId)] == _me) claims.remove((planId, wishId));
  }

  /// The plan's birthday person, or planNotFound when there is no such plan
  /// or it is the caller's own (Builds 5).
  String _person(String planId) {
    final person = planPeople[planId];
    if (person == null || person == _me) {
      throw const WishlistFailure(WishlistProblem.planNotFound);
    }
    return person;
  }

  WishState _stateOf(String planId, Wish wish) {
    if (_isChipIn(planId, wish)) return WishState.chipIn;
    return switch (claims[(planId, wish.id)]) {
      null => WishState.open,
      final holder when holder == _me => WishState.yours,
      _ => WishState.taken,
    };
  }

  /// Whether [wish] is [planId]'s chip-in's gift: the two links the same
  /// without the scheme, a leading "www." or a trailing slash, trimmed and
  /// lower-cased, as the server matches them (bday-3 Decided 8).
  bool _isChipIn(String planId, Wish wish) {
    final link = chipInLinks[planId];
    if (link == null) return false;
    final key = giftLinkKey(link);
    return key.isNotEmpty && key == giftLinkKey(wish.url);
  }

  void _check(String url, String? name) {
    final badName =
        name != null &&
        (name.trim() != name ||
            name.isEmpty ||
            name.runes.length > nameMaxLength);
    if (!isWishLink(url) || url.runes.length > urlMaxLength || badName) {
      throw const WishlistFailure(WishlistProblem.refused);
    }
  }
}

/// A link as the chip-in's mark matches it (bday-3 Decided 8): trimmed,
/// lower-cased, without "http://" or "https://", a leading "www." or
/// trailing slashes, as `plan_wishlist` does.
String giftLinkKey(String link) => link
    .trim()
    .toLowerCase()
    .replaceFirst(RegExp(r'^(https?://)?(www\.)?'), '')
    .replaceFirst(RegExp(r'/+$'), '');
