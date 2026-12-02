/// What a notification is about: one row of the bell's list, and the push
/// that goes with it. The same names as `notifications.kind` on the server
/// (`create_pushes` migration) and the `kind` in a push's data.
///
/// Sprint 6's kinds, Sprint 7's date polls, Sprint 8's birthdays and
/// Sprint 9's chat. Money and the bring list add theirs in their own
/// sprints.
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

  /// It's a friend's birthday today (`birthday`, Sprint 8): about no
  /// event; the actor is the person whose birthday it is.
  birthday('birthday'),

  /// A friend wrote in an event's chat (`chat_message`, Sprint 9): one
  /// push per message, but one bell row per chat until it is read, which
  /// counts the senders and the messages.
  chatMessage('chat_message');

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

  /// Whether it is about an event, and so carries the event's id. Only a
  /// birthday isn't.
  bool get aboutEvent => this != birthday;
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
