import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/events/rsvp_response.dart';

void main() {
  test('an answer is read by its stored name, and nothing else', () {
    for (final response in RsvpResponse.values) {
      expect(RsvpResponse.fromWire(response.wireName), response);
    }
    expect(RsvpResponse.values.map((response) => response.wireName), [
      'going',
      'maybe',
      'no',
    ]);
    for (final text in ['Going', 'cant', '']) {
      expect(() => RsvpResponse.fromWire(text), throwsFormatException);
    }
  });
}
