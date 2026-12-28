// How a pass's cost is shared out (plus-3, Part B): even with the leftover
// cents on the buyer, one amount typed and the rest even, and always to the
// cent.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/pass_split/pass_shares.dart';

PassShares even(int cents, List<String> people) =>
    PassShares.even(totalCents: cents, payerId: 'you', people: people);

int sum(PassShares shares) =>
    shares.amounts.values.fold(0, (total, cents) => total + cents);

void main() {
  const seven = ['you', 'b', 'c', 'd', 'e', 'f', 'g'];

  test('even gives the leftover cents to the buyer', () {
    final shares = even(2499, ['you', 'b', 'c', 'd', 'e']);
    expect(shares.amounts, {
      'you': 503,
      'b': 499,
      'c': 499,
      'd': 499,
      'e': 499,
    });
    expect(shares.isEven, isTrue);
  });

  test('one typed evens out the rest, as the board has it', () {
    final shares = even(2499, seven).type('g', 1000);
    expect(shares.amounts['g'], 1000);
    expect(shares.amounts['you'], 254);
    expect(shares.amounts['b'], 249);
    expect(sum(shares), 2499);
  });

  test('with the buyer\'s typed, the first others take the odd cents', () {
    final shares = even(1000, ['you', 'b', 'c', 'd']).type('you', 0 + 2);
    expect(shares.amounts, {'you': 2, 'b': 333, 'c': 333, 'd': 332});
  });

  test('an amount too big stops where everyone else has a cent', () {
    final shares = even(2499, seven).type('b', 99999);
    expect(shares.maxCents, 2493);
    expect(shares.amounts['b'], 2493);
    expect(shares.amounts.values.where((cents) => cents == 1), hasLength(6));
    expect(shares.everyonePays, isTrue);
  });

  test('the oldest typed gives way when what is left can\'t go round', () {
    final shares = even(1000, ['you', 'b', 'c']).type('b', 700).type('c', 600);
    expect(shares.typed, {'c': 600});
    expect(sum(shares), 1000);
  });

  test('the last one typed leaves someone to even out', () {
    final shares = even(1000, ['you', 'b']).type('b', 100).type('you', 300);
    expect(shares.amounts, {'you': 300, 'b': 700});
  });

  test('nothing typed goes back to an even share', () {
    final shares = even(1000, ['you', 'b']).type('b', 100).type('b', 0);
    expect(shares, even(1000, ['you', 'b']));
  });

  test('any typing at all comes to the total to the cent', () {
    for (final total in [299, 2499, 10001]) {
      var shares = even(total, seven);
      for (var i = 0; i < 200; i++) {
        shares = shares.type(seven[(i * 5) % 7], (i * 7919) % (total + 50));
        expect(sum(shares), total);
        expect(shares.everyonePays, isTrue);
      }
    }
  });

  test('a split read back is the one that was made', () {
    for (final made in [
      even(2499, seven),
      even(2499, seven).type('g', 1000),
      even(2499, seven).type('you', 1000),
      even(2499, seven).type('b', 800).type('c', 100),
      even(1000, ['you', 'b']).type('b', 100),
      even(1000, ['you', 'b']),
    ]) {
      final back = PassShares.of(
        made.amounts,
        totalCents: made.totalCents,
        payerId: 'you',
      );
      expect(back.amounts, made.amounts);
      expect(back.typed.length, lessThan(back.people.length));
    }
    expect(
      PassShares.of(
        even(2499, seven).amounts,
        totalCents: 2499,
        payerId: 'you',
      ).isEven,
      isTrue,
    );
  });

  test('fewer cents than people leaves someone with nothing', () {
    expect(even(3, seven).everyonePays, isFalse);
  });
}
