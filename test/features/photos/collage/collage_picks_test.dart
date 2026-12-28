// The photos picked for a collage (photos-2 Part B; V2CollagePick,
// V2CollagePickFull): up to six, numbered in the order they were picked.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/photos/collage/collage_picks.dart';

void main() {
  CollagePicks after(List<String> taps) =>
      taps.fold(const CollagePicks(), (picks, id) => picks.tapped(id));

  test('photos are numbered in the order they are picked', () {
    final picks = after(['c', 'a', 'b']);
    expect(picks.ids, ['c', 'a', 'b']);
    expect(picks.numberOf('c'), 1);
    expect(picks.numberOf('b'), 3);
    expect(picks.numberOf('z'), isNull);
  });

  test('taking one out closes the numbers up, and it comes back last', () {
    expect(after(['a', 'b', 'c', 'a']).ids, ['b', 'c']);
    expect(after(['a', 'b', 'c', 'a', 'a']).ids, ['b', 'c', 'a']);
  });

  test('a seventh waits until one of the six is taken out', () {
    final six = after(['a', 'b', 'c', 'd', 'e', 'f']);
    expect(six.isFull, isTrue);
    expect(six.tapped('g'), six);
    expect(six.tapped('b').tapped('g').ids, ['a', 'c', 'd', 'e', 'f', 'g']);
  });

  test('photos taken off the event leave the picks', () {
    final picks = after(['a', 'b', 'c']);
    expect(picks.among({'c', 'a', 'z'}).ids, ['a', 'c']);
    expect(picks.among({'a', 'b', 'c'}), same(picks));
    expect(picks.among(const {}).isEmpty, isTrue);
  });
}
