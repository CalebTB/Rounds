import '../../core/clock/phone_time_zone.dart';
import 'plan_amounts.dart';
import 'plan_bring.dart';
import 'plan_days.dart';
import 'plan_name.dart';
import 'plan_reading.dart';
import 'plan_span.dart';
import 'plan_times.dart';

export 'plan_reading.dart';

/// Reads a chat message for a plan (Chat piece 4, Builds 2): a name, days,
/// a time, an amount and "I'll bring …". Plain rules on the phone: it
/// sends nothing anywhere, uses no AI, and reads English only (Decided).
/// The hold menu's forms fill in from it (piece 4), and piece 6's chips
/// ask it what to offer.
///
/// Pure Dart: no widgets, no network and no strings file, so a test reads
/// it with any clock and zone.
abstract final class PlanReader {
  /// What [text] names, read on the phone's calendar in [zone] at [now]
  /// (an exact moment): a weekday is the next one to come, "tonight" is
  /// today with no time, and so on (`findDays`, `findTime`).
  static PlanReading read(String text, DateTime now, PhoneTimeZone zone) {
    // Curly quotes and odd spaces read as plain ones, one for one, so the
    // spans still line up with the message.
    final plain = text
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll(' ', ' ');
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
    final bring = findBring(plain);
    final taken = <PlanSpan>[...amountSpans, ?time?.span, ...days.spans];
    final name = findName(
      plain,
      taken: taken,
      amount: amount?.span,
      bring: bring?.span,
    );
    return PlanReading(
      name: name,
      days: days.days,
      time: time?.value,
      amountCents: amount?.value,
      bringItem: bring?.value,
    );
  }
}
