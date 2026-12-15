/// What a notification is about: one row of the bell's list, and the push
/// that goes with it. The same names as `notifications.kind` on the server
/// (`create_pushes` migration) and the `kind` in a push's data.
///
/// Sprint 6's kinds, Sprint 7's date polls, Sprint 8's birthdays,
/// Sprint 9's chat, Sprint 10's money and Sprint 12's bring list.
enum PushKind {
  /// A new event in your group (`event_new`).
  eventNew('event_new'),

  /// An event you replied to moved, or changed place (`event_changed`).
  eventChanged('event_changed'),

  /// An event you replied to was cancelled (`event_cancelled`).
  eventCancelled('event_cancelled'),

  /// The host nudged you to reply to an event (`rsvp_nudge`).
  rsvpNudge('rsvp_nudge'),

  /// The host nudged you to answer their Secret Santa (`santa_nudge`).
  santaNudge('santa_nudge'),

  /// Names are drawn for a Secret Santa you're in (`santa_drawn`).
  santaDrawn('santa_drawn'),

  /// A reminder before an event (`reminder`): a week, a day or 2 hours
  /// ahead.
  reminder('reminder'),

  /// A friend sent the group a date poll (`poll_new`).
  pollNew('poll_new'),

  /// The host nudged you to vote on their date poll (`poll_nudge`).
  pollNudge('poll_nudge'),

  /// The host picked the day for a date poll, which is now an event
  /// (`poll_picked`).
  pollPicked('poll_picked'),

  /// A friend's birthday is a week away (`birthday`, Sprint 8; a week
  /// ahead since Sprint 11): about no
  /// event; the actor is the person whose birthday it is.
  birthday('birthday'),

  /// A friend wrote in an event's chat (`chat_message`, Sprint 9): one
  /// push per message, but one bell row per chat until it is read, which
  /// counts the senders and the messages.
  chatMessage('chat_message'),

  /// A friend added a cost you're in (`expense_new`, Sprint 10): about the
  /// cost's event; the actor is the payer. Its data names the cost.
  expenseNew('expense_new'),

  /// The other side marked paid what was owed between you
  /// (`balance_paid`, Sprint 10): about no event, as it can span several;
  /// the actor is who marked it. It only tells.
  balancePaid('balance_paid'),

  /// Someone you owe nudged you to pay them back (`balance_nudge`, Sprint
  /// 10): about no event; the actor is who nudged.
  balanceNudge('balance_nudge'),

  /// The host took off the bring list the thing you'd claimed
  /// (`slot_removed`, Sprint 12): about the event; the actor is the host.
  /// Its data names the thing (`label`). It only tells.
  slotRemoved('slot_removed'),

  /// A friend wrote in a group's crew chat (`crew_message`, Chat piece 2):
  /// as [chatMessage], one push per message and one bell row per crew chat
  /// until it is read, but about the group, not an event. It only tells.
  crewMessage('crew_message'),

  /// The host, or Rounds by itself, nudged you about an event
  /// (`event_nudge`, nudges-1): to answer, to pay your share, to bring
  /// something, or several at once in one push. Its data says which
  /// (`asks`) and whether it was automatic.
  eventNudge('event_nudge');

  const PushKind(this.serverName);

  /// The kind's name on the server and in a push's data.
  final String serverName;

  /// The kind [name] stands for, or null for one this build doesn't know,
  /// such as a later sprint's.
  static PushKind? fromServer(String? name) {
    for (final kind in values) {
      if (kind.serverName == name) return kind;
    }
    return null;
  }

  /// Whether it is about the event's Secret Santa rather than the event, so
  /// tapping it opens the Secret Santa.
  bool get isSanta => this == santaNudge || this == santaDrawn;

  /// Whether it is about an event, and so carries the event's id. A
  /// birthday isn't, and nor is a balance marked paid or a balance nudge,
  /// which can span events, or a crew chat's message, which is the
  /// group's.
  bool get aboutEvent =>
      this != birthday &&
      this != balancePaid &&
      this != balanceNudge &&
      this != crewMessage;

  /// Whether it is something that needs you, so its push rings the bell
  /// (Motion 9). A chat message, a balance marked paid and a thing taken
  /// off the bring list only tell, and get the bell's dot alone (Sprint 9;
  /// MotionNav: "The bell rings only for things that need you. Chat
  /// messages just get the dot."), as does a crew chat's message.
  bool get needsYou =>
      this != chatMessage &&
      this != crewMessage &&
      this != balancePaid &&
      this != slotRemoved;
}

/// How far ahead of an event a reminder goes: `reminders.kind` and a
/// reminder notification's `lead` on the server.
enum ReminderLead {
  week('week'),
  day('day'),
  hours('hours');

  const ReminderLead(this.serverName);

  final String serverName;

  static ReminderLead? fromServer(String? name) {
    for (final lead in values) {
      if (lead.serverName == name) return lead;
    }
    return null;
  }
}
