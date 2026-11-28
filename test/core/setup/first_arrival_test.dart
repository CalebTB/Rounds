import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/setup/first_arrival.dart';

void main() {
  test('unarmed, it is not the first arrival', () {
    final arrival = FirstArrival();
    expect(arrival.pending, isFalse);
    expect(arrival.take(), isFalse);
  });

  test('armed, the shell can peek and Home takes it once', () {
    final arrival = FirstArrival()..arm();
    expect(arrival.pending, isTrue);
    expect(arrival.pending, isTrue, reason: 'peeking leaves it');
    expect(arrival.take(), isTrue);
    expect(arrival.pending, isFalse);
    expect(arrival.take(), isFalse);
  });
}
