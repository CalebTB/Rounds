import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_line.dart';
import '../chat/chat_line_words.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import '../money/money_words.dart';
import 'made_line_reading.dart';
import 'plan_item_words.dart';

/// A grey line's words for a plan made from a message (V2ChatMadeLines),
/// split round its [link]: what was made, which the line underlines.
typedef MadeLineShown = ({String before, String? link, String after});

/// Stands in for the link while the sentence is put together, so the
/// strings file keeps the whole sentence and its word order.
const _mark = '';

/// How the line for [line] reads, naming what was made from [reading]:
///
/// - "You added **chips** to the bring list"
/// - "Dana split **$40 for ice and drinks** among 8"
/// - "Sam made **Leftovers lunch**, Sun at 1 PM"
/// - "Priya started a date poll for **Game night**"
///
/// With no [reading] (it can't be seen, or isn't read yet) it names
/// nothing and has no link: "Sam made an event". [viewerId]'s own reads
/// "You …". A start this coming week reads as its weekday ("Sun"), a later
/// one as its date ("Sat, Nov 21"), on this phone's clock in [zone].
MadeLineShown madeLineWords(
  AppLocalizations words,
  ChatLineMade line,
  MadeLineReading? reading, {
  required String? viewerId,
  required PhoneTimeZone zone,
  required CalendarDay today,
  required bool twentyFourHour,
}) {
  final name = line.actorId != null && line.actorId == viewerId
      ? words.chatYou
      : line.actorName ?? words.santaSomeoneWhoLeft;
  if (reading == null) {
    return (
      before: words.chatLineText(
        line,
        zone,
        viewerId: viewerId,
        twentyFourHour: twentyFourHour,
      ),
      link: null,
      after: '',
    );
  }
  final (sentence, link) = switch (line.made) {
    ChatMade.bring => (
      words.chatMadeBring(name, _mark),
      planItemInSentence(reading.name),
    ),
    ChatMade.cost => (
      words.chatMadeCost(name, _mark, reading.count ?? 0),
      words.chatMadeCostWhat(
        words.amount(reading.amountCents ?? 0),
        planItemInSentence(reading.name),
      ),
    ),
    ChatMade.event => (
      switch (reading.start) {
        final start? => words.chatMadeEvent(
          name,
          _mark,
          _when(words, start, zone, today, twentyFourHour),
        ),
        null => words.chatMadeEventNoDay(name, _mark),
      },
      reading.name,
    ),
    ChatMade.poll => (words.chatMadePoll(name, _mark), reading.name),
  };
  final at = sentence.indexOf(_mark);
  return (
    before: sentence.substring(0, at),
    link: link,
    after: sentence.substring(at + _mark.length),
  );
}

/// An event's start in the line: "Sun at 1 PM", "Sun", or past this
/// coming week "Sat, Nov 21 at 5 PM".
String _when(
  AppLocalizations words,
  EventStart start,
  PhoneTimeZone zone,
  CalendarDay today,
  bool twentyFourHour,
) {
  bool soon(CalendarDay day) {
    final ahead = today.daysUntil(day);
    return ahead >= 0 && ahead < DateTime.daysPerWeek;
  }

  return switch (start) {
    StartsAt(:final moment) => () {
      final clock = zone.wallClock(moment);
      final time = words.eventClockTime(clock, twentyFourHour: twentyFourHour);
      return soon(zone.dayOf(moment))
          ? words.chatMadeWhenSoon(clock, time)
          : words.inboxDayAt(clock, time);
    }(),
    StartsOn(:final day) =>
      soon(day)
          ? words.chatMadeDaySoon(day.toDateTime())
          : words.eventDay(day.toDateTime()),
  };
}
