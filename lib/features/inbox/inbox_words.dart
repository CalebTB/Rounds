import '../../core/clock/phone_time_zone.dart';
import '../../core/pushes/push_kind.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import '../money/money_words.dart';
import '../money/pass_cost_words.dart';
import '../nudge_voice/nudge_line.dart';
import '../nudge_voice/voiced_nudge.dart';
import 'inbox_item.dart';

/// A row's sentence, around the actor's name, which shows in bold
/// (MvpInbox's `callout-strong`): [name] is null for a sentence with no
/// one in it, such as a reminder's, and all of it is then in [before].
typedef InboxSentence = ({String before, String? name, String after});

/// How the bell's list words its rows (MvpInbox), from the strings file in
/// the phone's region (Sprint 1, decision 22).
///
/// An event's start reads on this phone: a timed event in the phone's own
/// zone, so one made for 8 PM Central reads 9 PM on a phone in Eastern,
/// and a day with no time the same date everywhere.
extension InboxWords on AppLocalizations {
  /// Stands in for the actor's name while the sentence is made, so the
  /// name can be found again whatever the title holds. A private-use
  /// character, never typed.
  static const _nameMark = '\u{E000}';

  /// A row's sentence: "Marcus invited you to Holiday party, Sat, Dec 12."
  /// A date poll's: "Sam wants to find a date for Game night." (MvpInbox),
  /// and once picked, the day on this phone. A chat's: "Priya and 2 others
  /// wrote in the Friendsgiving chat." (MvpInbox), the others counted from
  /// everyone who wrote, less the latest sender; a crew chat's the same,
  /// "Jordan and 2 others wrote in the crew chat." (V2CrewChatBell). The
  /// money rows' amounts
  /// read as the money screens write them (`MoneyWords.amount`): "Jordan
  /// nudged you about $18." (MvpInbox).
  ///
  /// A nudge sent in the Playful or Dry voice says the event's name and
  /// then its push's sentence: "Game night · Sam is saving you a spot. Are
  /// you in?" (plus-2, Decided 26).
  InboxSentence inboxSentence(
    InboxItem item,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) {
    final voiced = item.voiced;
    final marked = voiced != null
        ? _voiced(item, voiced, zone, twentyFourHour)
        : _marked(item, zone, twentyFourHour);
    final at = marked.indexOf(_nameMark);
    if (at < 0) return (before: marked, name: null, after: '');
    final name = item.actorName ?? inboxSomeone;
    return (
      before: marked.substring(0, at),
      name: name,
      // "You owe Sam $12.50. Sam remembers.": named again, not in bold.
      after: marked
          .substring(at + _nameMark.length)
          .replaceAll(_nameMark, name),
    );
  }

  /// A row's sentence with [_nameMark] where the actor's name goes.
  String _marked(InboxItem item, PhoneTimeZone zone, bool twentyFourHour) {
    final title = item.title;
    // A money row is read only with what its sentence says
    // (`InboxRowReader`).
    String money(int? cents) => amount(cents!);
    // Only a date poll's rows before its pick and a birthday have no day;
    // no other kind is read without one (`InboxRowReader`).
    EventStart start() => item.start!;
    String day() => _day(start(), zone);
    String dayAndTime() => _dayAndTime(start(), zone, twentyFourHour);
    String about(String Function(String name) words) => words(_nameMark);
    return switch (item.kind) {
      PushKind.eventNew => about((n) => inboxEventNew(n, title, day())),
      PushKind.eventChanged => about(
        (n) => switch ((
          item.changed.contains(InboxChange.time),
          item.changed.contains(InboxChange.place),
        )) {
          (true, true) => inboxEventMovedAndNewPlace(n, title, dayAndTime()),
          (true, false) => inboxEventMoved(n, title, dayAndTime()),
          (false, true) => inboxEventNewPlace(n, title),
          (false, false) => inboxEventChanged(n, title),
        },
      ),
      PushKind.eventCancelled => about(
        (n) => inboxEventCancelled(n, title, day()),
      ),
      PushKind.rsvpNudge => about((n) => inboxRsvpNudge(n, title, day())),
      // Read only with what it asks (`InboxRowReader`).
      PushKind.eventNudge => switch (item.nudge!) {
        InboxNudge.answer => about((n) => inboxRsvpNudge(n, title, day())),
        InboxNudge.answerAndMore ||
        InboxNudge.other => about((n) => inboxEventNudge(n, title, day())),
        InboxNudge.autoAnswer ||
        InboxNudge.autoOther => inboxEventNudgeAuto(title, day()),
      },
      PushKind.santaNudge => about((n) => inboxSantaNudge(n, title)),
      PushKind.santaDrawn => about((n) => inboxSantaDrawn(n, title)),
      PushKind.reminder => switch (item.lead) {
        ReminderLead.hours => inboxReminderHours(
          title,
          _time(start(), zone, twentyFourHour) ?? day(),
        ),
        ReminderLead.day => inboxReminderDay(title, dayAndTime()),
        ReminderLead.week || null => inboxReminderWeek(title, dayAndTime()),
      },
      PushKind.pollNew => about((n) => inboxPollNew(n, title)),
      PushKind.pollNudge => about((n) => inboxPollNudge(n, title)),
      PushKind.pollPicked => about(
        (n) => inboxPollPicked(n, title, dayAndTime()),
      ),
      PushKind.birthday => about(inboxBirthday),
      PushKind.chatMessage => about(
        (n) => inboxChatMessage(
          item.senderCount > 1 ? item.senderCount - 1 : 0,
          n,
          title,
        ),
      ),
      PushKind.crewMessage => about(
        (n) => inboxCrewMessage(
          item.senderCount > 1 ? item.senderCount - 1 : 0,
          n,
        ),
      ),
      PushKind.expenseNew => about(
        (n) => inboxExpenseNew(
          n,
          money(item.amountCents),
          item.note ?? '',
          title,
          money(item.shareCents),
        ),
      ),
      PushKind.balancePaid => about(
        (n) => switch (item.paidBy) {
          InboxPaidBy.creditor => inboxBalancePaidByCreditor(
            n,
            money(item.amountCents),
          ),
          InboxPaidBy.debtor ||
          null => inboxBalancePaidByDebtor(n, money(item.amountCents)),
        },
      ),
      PushKind.balanceNudge => about(
        (n) => inboxBalanceNudge(n, money(item.amountCents)),
      ),
      // Read only with how many and your share (`InboxRowReader`).
      PushKind.passSplit => about(
        (n) => passCostInboxLine(n, item.peopleCount!, item.shareCents!),
      ),
      // Read only with its thing (`InboxRowReader`).
      PushKind.slotRemoved => about(
        (n) => inboxSlotRemoved(n, item.label!, title),
      ),
      // A friend's birthday plan (bday-1): its push's words, the friend in
      // bold.
      PushKind.birthdayHeadsUp => about(inboxBirthdayHeadsUp),
      PushKind.birthdayLastCall => about(inboxBirthdayLastCall),
      PushKind.birthdayToday => about(inboxBirthdayToday),
      // The event's chat asks for photos (photos-2): nobody is behind it.
      PushKind.photoAsk =>
        item.night ? inboxPhotoAsk(title) : inboxPhotoAskDay(title),
      // Never read (`InboxRowReader`): the card's push leaves no row.
      PushKind.birthdayCard => throw StateError(item.kind.serverName),
    };
  }

  /// A nudge's sentence in the voice it was sent in, after its event's
  /// name. A balance nudge is about no event, so it is the sentence alone.
  String _voiced(
    InboxItem item,
    VoicedNudge nudge,
    PhoneTimeZone zone,
    bool twentyFourHour,
  ) {
    final start = item.start;
    final sentence = nudgeLine(nudge.line, nudge.voice, (
      name: _nameMark,
      when: start == null
          ? ''
          : eventWhen(start, zone, twentyFourHour: twentyFourHour),
      amount: item.amountCents == null ? '' : amount(item.amountCents!),
      note: nudge.note,
      label: nudge.label,
      label2: nudge.label2,
    ));
    return item.title.isEmpty ? sentence : nudgeVoiceBell(item.title, sentence);
  }

  /// A row's sentence as one line of words, for a screen reader.
  String inboxSentenceText(
    InboxItem item,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) {
    final words = inboxSentence(item, zone, twentyFourHour: twentyFourHour);
    return '${words.before}${words.name ?? ''}${words.after}';
  }

  /// Under this many hours ago, a row says how many hours ("2 hours ago");
  /// from then until midnight, the time it came ("12:40 PM"), as MvpInbox
  /// draws its New rows.
  static const hoursAgoUnder = 4;

  /// A row's meta line (V2Inbox): its group's name, then [when]: "The
  /// Usuals · 2 hours ago". [when] alone for a row with no group's name.
  String inboxMeta(String? groupName, String when) =>
      groupName == null ? when : inboxGroupAndWhen(groupName, when);

  /// When a row came, as MvpInbox writes it: "Just now", "20 minutes ago",
  /// "2 hours ago", the time earlier today ("12:40 PM"), "Yesterday", the
  /// weekday within the week ("Monday"), "Last week", then the date ("Nov
  /// 3", with its year from an earlier year). Days are this phone's
  /// calendar's at [now].
  String inboxWhenCame(
    DateTime createdAt, {
    required DateTime now,
    required PhoneTimeZone zone,
    required bool twentyFourHour,
  }) {
    final ago = now.difference(createdAt);
    if (ago.inMinutes < 1) return inboxJustNow;
    if (ago.inHours < 1) return inboxMinutesAgo(ago.inMinutes);
    if (ago.inHours < hoursAgoUnder) return inboxHoursAgo(ago.inHours);
    final today = zone.dayOf(now);
    final came = zone.dayOf(createdAt);
    final days = came.daysUntil(today);
    if (days <= 0) {
      return eventClockTime(
        zone.wallClock(createdAt),
        twentyFourHour: twentyFourHour,
      );
    }
    if (days == 1) return inboxYesterday;
    if (days < DateTime.daysPerWeek) return inboxWeekday(came.toDateTime());
    if (days < DateTime.daysPerWeek * 2) return inboxLastWeek;
    return came.year == today.year
        ? inboxDate(came.toDateTime())
        : inboxDateWithYear(came.toDateTime());
  }

  /// The event's day on this phone: "Sat, Dec 12".
  String _day(EventStart start, PhoneTimeZone zone) =>
      eventDay(start.dayIn(zone).toDateTime());

  /// The event's day and time on this phone, "Sat, Nov 21 at 5 PM", or its
  /// day alone for a day with no time.
  String _dayAndTime(
    EventStart start,
    PhoneTimeZone zone,
    bool twentyFourHour,
  ) {
    final time = _time(start, zone, twentyFourHour);
    final day = start.dayIn(zone).toDateTime();
    return time == null ? eventDay(day) : inboxDayAt(day, time);
  }

  /// The event's time on this phone's clock, or null with no time.
  String? _time(EventStart start, PhoneTimeZone zone, bool twentyFourHour) =>
      switch (start) {
        StartsAt(:final moment) => eventClockTime(
          zone.wallClock(moment),
          twentyFourHour: twentyFourHour,
        ),
        StartsOn() => null,
      };
}
