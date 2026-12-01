/// What a nudge is about (`send_nudge`'s `nudge_kind`, `nudges.kind`).
enum NudgeKind {
  /// The guest list's Nudge: they haven't replied to the event (MvpGuests).
  rsvp('rsvp'),

  /// Secret Santa host setup's Nudge: they haven't said "I'm in" or "Not
  /// this year", before the draw (MvpSantaHost).
  santa('santa'),

  /// The host's Nudge on a date poll: they haven't voted on any day yet
  /// (MvpPollHost, Sprint 7).
  poll('poll');

  const NudgeKind(this.wire);

  /// The kind as the server names it.
  final String wire;
}
