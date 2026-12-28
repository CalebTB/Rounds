/// What a notification is about: one row of the bell's list, and the push
/// that goes with it. The same names as `notifications.kind` on the server
/// (`create_pushes` migration) and the `kind` in a push's data.
///
/// Sprint 6's kinds, Sprint 7's date polls, Sprint 8's birthdays,
/// Sprint 9's chat, Sprint 10's money, Sprint 12's bring list, the
/// birthday plan's (bday-1), and the split of a Rounds+ pass (plus-3).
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
  eventNudge('event_nudge'),

  /// A friend's birthday plan opened (`birthday_heads_up`, bday-1): at 9 AM
  /// in your zone, 14 days ahead. Its data names the plan (`plan_id`),
  /// which tapping opens (Part B). The actor is the birthday person.
  birthdayHeadsUp('birthday_heads_up'),

  /// The day before a friend's card goes out, to you, who haven't signed
  /// (`birthday_last_call`, bday-1). Opens the plan, as the heads-up does.
  birthdayLastCall('birthday_last_call'),

  /// Your card came (`birthday_card`, bday-1), to the birthday person: it
  /// gets through the group's mute and the Birthdays switch. It leaves no
  /// bell row; tapping it opens Home with the envelope up (Part D).
  birthdayCard('birthday_card'),

  /// It's a friend's birthday (`birthday_today`, bday-1): about the group,
  /// whose crew chat it opens (Part B). It only tells.
  birthdayToday('birthday_today'),

  /// Whoever bought your group's Rounds+ split what it cost, and you're in
  /// it (`pass_split`, plus-3): about the group, not an event; the actor is
  /// the buyer, whom it opens Settle up with.
  passSplit('pass_split'),

  /// The morning after an event you were going to, in a group with Rounds+
  /// (`photo_ask`, photos-2): its chat asks for photos, which it opens. It
  /// has no actor, and its data says whether the event was at night
  /// (`night`). It only tells.
  photoAsk('photo_ask');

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
  /// which can span events, or a crew chat's message or the split of a
  /// Rounds+ pass, which are the group's.
  bool get aboutEvent =>
      this != birthday &&
      this != balancePaid &&
      this != balanceNudge &&
      this != crewMessage &&
      this != passSplit &&
      !isBirthdayPlan;

  /// Whether it is about a birthday plan (bday-1), and so carries the
  /// plan's id rather than an event's.
  bool get isBirthdayPlan =>
      this == birthdayHeadsUp ||
      this == birthdayLastCall ||
      this == birthdayCard ||
      this == birthdayToday;

  /// Whether it is something that needs you, so its push rings the bell
  /// (Motion 9). A chat message, a balance marked paid and a thing taken
  /// off the bring list only tell, and get the bell's dot alone (Sprint 9;
  /// MotionNav: "The bell rings only for things that need you. Chat
  /// messages just get the dot."), as does a crew chat's message.
  /// A friend's birthday today and your own card only tell too: the
  /// heads-up and the last call ask you to sign (bday-1). Photos asked for
  /// are welcome, not owed (photos-2).
  bool get needsYou =>
      this != chatMessage &&
      this != crewMessage &&
      this != balancePaid &&
      this != slotRemoved &&
      this != birthdayCard &&
      this != birthdayToday &&
      this != photoAsk;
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
