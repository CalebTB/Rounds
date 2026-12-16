import '../../core/clock/phone_time_zone.dart';
import '../chat/chat_room.dart';
import '../chat_plan/plan_amounts.dart';
import '../chat_plan/plan_bring.dart';
import '../chat_plan/plan_days.dart';
import '../chat_plan/plan_reader.dart';
import '../chat_plan/plan_span.dart';
import '../chat_plan/plan_times.dart';
import '../chat_plan/plan_action.dart';

/// At most this many chips under a message, then Not now (Chat piece 6,
/// Builds 2).
const int mostSuggestions = 2;

/// Which chips a message offers (Chat piece 6, Builds 1 and 2), in the
/// order the message says them, at most [mostSuggestions]:
///
/// - "I'll bring chips": Add to bring list, in an event's chat whose bring
///   list is on ([bringListOn]);
/// - an amount: Split it, in an event's chat;
/// - two or more days: Start a date poll, in a crew chat;
/// - one day, with or without a time: Make it an event, in a crew chat.
///
/// The crew chat never offers Add to bring list or Split it, and an event's
/// chat never starts a new plan (Caleb, Dec 15). An action is
/// offered only once its form is built ([ready]).
List<PlanAction> suggestedActions({
  required String text,
  required PlanReading reading,
  required ChatRoom room,
  required bool bringListOn,
  required bool Function(PlanAction action) ready,
  required DateTime now,
  required PhoneTimeZone zone,
}) {
  final event = room is EventChatRoom;
  final offered = <PlanAction>[
    if (reading.bringItem != null && event && bringListOn) PlanAction.bring,
    if (reading.amountCents != null && event) PlanAction.split,
    if (reading.manyDays && !event) PlanAction.poll,
    if (reading.days.length == 1 && !event) PlanAction.event,
  ].where(ready).toList();
  if (offered.length < 2) return offered;
  final said = _whereSaid(text, now, zone);
  offered.sort((a, b) => (said[a] ?? 0).compareTo(said[b] ?? 0));
  return offered.take(mostSuggestions).toList();
}

/// Where in [text] each kind of plan starts, by character, read as
/// `PlanReader.read` reads it: an amount at its figure, bringing at its
/// verb, days at the first one named.
Map<PlanAction, int> _whereSaid(String text, DateTime now, PhoneTimeZone zone) {
  // The reader's own reading of curly quotes and odd spaces, one for one,
  // so the places line up with its spans.
  final plain = text
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll(' ', ' ');
  final amount = findAmount(plain);
  final amountSpans = [?amount?.span];
  final time = findTime(plain, taken: amountSpans);
  final days = findDays(
    plain,
    today: zone.dayOf(now),
    now: zone.timeOf(now),
    time: time?.value,
    taken: [...amountSpans, ?time?.span],
  );
  final firstDay = days.spans.isEmpty
      ? null
      : days.spans.map((PlanSpan span) => span.start).reduce(_least);
  return {
    if (amount != null) PlanAction.split: amount.span.start,
    if (findBring(plain) case final bring?) PlanAction.bring: bring.span.start,
    if (firstDay != null) ...{
      PlanAction.poll: firstDay,
      PlanAction.event: firstDay,
    },
  };
}

int _least(int a, int b) => a < b ? a : b;
