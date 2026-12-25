// The wishlist's fake (bday-2, Part A) behaves as the server does, so
// Part B's screens are tested against the same rules: a claim is the
// claimer's alone, the owner never reads a claim, the eleventh link is
// refused, and removing a wish removes its claims.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';

import '../../support/fake_birthday_repository.dart';
import '../../support/fake_wishlist_repository.dart';

Matcher failsWith(WishlistProblem problem) => throwsA(
  isA<WishlistFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late String me;
  late FakeWishlistRepository fake;

  setUp(() {
    me = BdayPeople.caleb;
    fake = FakeWishlistRepository.boards(caller: () => me);
  });

  Future<List<WishState>> states() async => [
    for (final wish in await fake.forPlan(BdayPeople.priyaPlan)) wish.state,
  ];

  test('the boards: Cookbook taken, Film camera Caleb\'s', () async {
    expect(await states(), [
      WishState.open,
      WishState.open,
      WishState.taken,
      WishState.yours,
      WishState.open,
    ]);
    expect(await fake.mine(), calebWishes);
  });

  test(
    'another friend sees Caleb\'s claim as taken, and can\'t claim it',
    () async {
      me = BdayPeople.sam;
      expect((await states())[3], WishState.taken);
      expect(
        fake.claim(BdayPeople.priyaPlan, BdayWishes.filmCamera),
        failsWith(WishlistProblem.taken),
      );
      await fake.unclaim(BdayPeople.priyaPlan, BdayWishes.filmCamera);
      me = BdayPeople.caleb;
      expect((await states())[3], WishState.yours);
    },
  );

  test('Priya never reads her own plan\'s list', () async {
    me = BdayPeople.priya;
    expect(
      fake.forPlan(BdayPeople.priyaPlan),
      failsWith(WishlistProblem.planNotFound),
    );
    expect(await fake.mine(), priyaWishes);
  });

  test('the eleventh link is refused', () async {
    for (var i = calebWishes.length; i < 10; i++) {
      await fake.add(url: 'https://example.com/$i');
    }
    expect(
      fake.add(url: 'https://example.com/11'),
      failsWith(WishlistProblem.refused),
    );
  });

  test('removing a claimed wish removes its claim', () async {
    me = BdayPeople.priya;
    await fake.remove(BdayWishes.filmCamera);
    me = BdayPeople.caleb;
    expect(await states(), hasLength(4));
    expect(fake.claims.keys.map((key) => key.$2), [BdayWishes.cookbook]);
  });
}
