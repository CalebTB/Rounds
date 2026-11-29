/// A person's answer to "Are you in?", separate from their RSVP (Sprint 3
/// note, decision 3). No answer yet is no answer at all (null), never one of
/// these: nothing is picked until you answer, and someone with no answer is
/// left out of the draw.
enum SantaAnswer {
  /// "I'm in". `ss_participants.joined` is true.
  joined(true),

  /// "Not this year". `ss_participants.joined` is false.
  notThisYear(false);

  const SantaAnswer(this.joinedOnWire);

  /// How `ss_participants.joined` stores it.
  final bool joinedOnWire;

  /// The answer `ss_participants.joined` [joined] stores.
  static SantaAnswer fromWire(bool joined) =>
      joined ? SantaAnswer.joined : SantaAnswer.notThisYear;
}
