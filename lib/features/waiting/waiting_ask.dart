/// One of the lists Who hasn't shows, and what a nudge asks of someone on
/// it (nudges-1): `event_waiting`'s keys and `nudge_all`'s `asks`.
enum WaitingAsk {
  /// No answer yet: they haven't answered the event.
  answer('answer'),

  /// Haven't paid: they owe on one of the event's costs.
  pay('pay'),

  /// Bringing nothing yet: Going or Maybe with nothing claimed while the
  /// bring list has something open.
  bring('bring');

  const WaitingAsk(this.wire);

  /// The list as the server names it.
  final String wire;
}
