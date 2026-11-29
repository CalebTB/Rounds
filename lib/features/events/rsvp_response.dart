/// A person's answer to an event. No answer yet is no response at all
/// (null), never one of these: nothing is picked until you answer.
enum RsvpResponse {
  going('going'),
  maybe('maybe'),

  /// The board's "Can't go".
  no('no');

  const RsvpResponse(this.wireName);

  /// How `rsvps.response` stores it.
  final String wireName;

  /// The answer [wireName] stores. Throws a [FormatException] for any
  /// other text.
  static RsvpResponse fromWire(String wireName) {
    for (final response in values) {
      if (response.wireName == wireName) return response;
    }
    throw FormatException('Not an RSVP response', wireName);
  }
}
