import 'package:flutter/foundation.dart';

/// One of Settings' four "Notify me about" switches (MvpSettings).
enum PrefSwitch { eventReminders, rsvpNudges, chatMessages, balanceReminders }

/// How long before an event a reminder comes: Settings' three tiles, in
/// the board's order. [wire] is the server's word for it.
enum LeadTime {
  week('week'),
  day('day'),
  hours('hours');

  const LeadTime(this.wire);

  final String wire;
}

/// What a person wants pushed to them (`notification_prefs`, Sprint 11):
/// the four switches and the reminder times, any combination of them,
/// none included. Everything is on until they change it.
@immutable
class NotificationPrefs {
  const NotificationPrefs({
    required this.eventReminders,
    required this.rsvpNudges,
    required this.chatMessages,
    required this.balanceReminders,
    required this.leadTimes,
  });

  /// Everything on, as a person starts.
  static final allOn = NotificationPrefs(
    eventReminders: true,
    rsvpNudges: true,
    chatMessages: true,
    balanceReminders: true,
    leadTimes: Set.unmodifiable(LeadTime.values),
  );

  final bool eventReminders;
  final bool rsvpNudges;
  final bool chatMessages;
  final bool balanceReminders;
  final Set<LeadTime> leadTimes;

  /// Whether [which] is on.
  bool isOn(PrefSwitch which) => switch (which) {
    PrefSwitch.eventReminders => eventReminders,
    PrefSwitch.rsvpNudges => rsvpNudges,
    PrefSwitch.chatMessages => chatMessages,
    PrefSwitch.balanceReminders => balanceReminders,
  };

  /// The same, with [which] turned [on].
  NotificationPrefs withSwitch(PrefSwitch which, bool on) => NotificationPrefs(
    eventReminders: which == PrefSwitch.eventReminders ? on : eventReminders,
    rsvpNudges: which == PrefSwitch.rsvpNudges ? on : rsvpNudges,
    chatMessages: which == PrefSwitch.chatMessages ? on : chatMessages,
    balanceReminders: which == PrefSwitch.balanceReminders
        ? on
        : balanceReminders,
    leadTimes: leadTimes,
  );

  /// The same, with the reminder [time] picked or not.
  NotificationPrefs withLeadTime(LeadTime time, bool on) => NotificationPrefs(
    eventReminders: eventReminders,
    rsvpNudges: rsvpNudges,
    chatMessages: chatMessages,
    balanceReminders: balanceReminders,
    leadTimes: Set.unmodifiable(
      on ? {...leadTimes, time} : leadTimes.difference({time}),
    ),
  );

  /// The server's row. Throws a [TypeError] or [FormatException] for
  /// anything else.
  factory NotificationPrefs.fromJson(Map<String, dynamic> json) {
    final times = (json['lead_times'] as List).cast<String>();
    return NotificationPrefs(
      eventReminders: json['event_reminders'] as bool,
      rsvpNudges: json['rsvp_nudges'] as bool,
      chatMessages: json['chat_messages'] as bool,
      balanceReminders: json['balance_reminders'] as bool,
      leadTimes: Set.unmodifiable({
        for (final time in LeadTime.values)
          if (times.contains(time.wire)) time,
      }),
    );
  }

  /// The whole row, as `set_notification_prefs` takes it, the reminder
  /// times in the board's order.
  Map<String, Object> toJson() => {
    'event_reminders': eventReminders,
    'rsvp_nudges': rsvpNudges,
    'chat_messages': chatMessages,
    'balance_reminders': balanceReminders,
    'lead_times': [
      for (final time in LeadTime.values)
        if (leadTimes.contains(time)) time.wire,
    ],
  };

  @override
  bool operator ==(Object other) =>
      other is NotificationPrefs &&
      other.eventReminders == eventReminders &&
      other.rsvpNudges == rsvpNudges &&
      other.chatMessages == chatMessages &&
      other.balanceReminders == balanceReminders &&
      setEquals(other.leadTimes, leadTimes);

  @override
  int get hashCode => Object.hash(
    eventReminders,
    rsvpNudges,
    chatMessages,
    balanceReminders,
    Object.hashAllUnordered(leadTimes),
  );

  @override
  String toString() => 'NotificationPrefs(${toJson()})';
}
