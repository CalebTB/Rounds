import '../../core/clock/clock_time.dart';
import 'plan_span.dart';

/// Finds the time of day in a message (Chat piece 4, Builds 2), skipping
/// what lies in [taken] (the amount). Returns the first one said:
///
/// - with AM or PM, as said: "7pm", "7:30 PM", "10am", "7p";
/// - "noon" or "midday" is 12 PM, "midnight" 12 AM;
/// - after "at", "@" or "around", or with a colon, a time without AM or PM
///   reads 1 to 11 as PM, 12 as noon, and 13 to 23 as written: "at 1" is
///   1 PM, "7:30" is 7:30 PM, "19:00" is 7 PM (Decided, the reader's
///   rules).
///
/// A bare number ("8 people") is never a time.
Found<ClockTime>? findTime(String text, {Iterable<PlanSpan> taken = const []}) {
  final found = <Found<ClockTime>>[];
  void add(Match match, ClockTime? time) {
    final span = spanOf(match);
    if (time == null || taken.any((t) => spansOverlap(t, span))) return;
    found.add((value: time, span: span));
  }

  for (final match in _withHalf.allMatches(text)) {
    add(match, _halfOfDay(match[1]!, match[2], match[3]!));
  }
  for (final match in _named.allMatches(text)) {
    final word = match[1]!.toLowerCase();
    add(
      match,
      word == 'midnight' ? ClockTime.midnight : const ClockTime(12, 0),
    );
  }
  for (final pattern in [_afterAt, _withColon]) {
    for (final match in pattern.allMatches(text)) {
      final span = spanOf(match);
      if (found.any((f) => spansOverlap(f.span, span))) continue;
      add(match, _noHalf(match[1]!, match[2]));
    }
  }
  if (found.isEmpty) return null;
  found.sort((a, b) => a.span.start.compareTo(b.span.start));
  return found.first;
}

/// "at 7pm", "7:30 PM", "10 a.m.", "7p".
final _withHalf = RegExp(
  r'(?:(?:\bat|\baround|\bby|@)\s*)?\b(\d{1,2})(?::(\d{2}))?'
  r'(\s*(?:a\.m\.?|p\.m\.?|am|pm)|[ap])(?![a-z])',
  caseSensitive: false,
);

/// "noon", "at midnight".
final _named = RegExp(
  r'(?:\b(?:at|around|by)\s+)?\b(noon|midday|midnight)\b',
  caseSensitive: false,
);

/// "at 1", "@ 7:30", "around 8 o'clock".
final _afterAt = RegExp(
  r"(?:\bat|\baround|@)\s*(\d{1,2})(?::(\d{2}))?(?:\s*o'?clock)?"
  r'(?![\d:/.%a-z]|\s*(?:people|ppl|of\b|guests|friends|min|hour|hr|day|week))',
  caseSensitive: false,
);

/// "7:30", "19:00".
final _withColon = RegExp(r'(?<![\d:$.])(\d{1,2}):(\d{2})(?![\d:])');

/// A time said with AM or PM: 1 to 12 only.
ClockTime? _halfOfDay(String hourText, String? minuteText, String half) {
  final hour = int.parse(hourText);
  final minute = minuteText == null ? 0 : int.parse(minuteText);
  if (hour < 1 || hour > 12 || minute > 59) return null;
  final pm = half.trim().toLowerCase().startsWith('p');
  return ClockTime(hour % 12 + (pm ? 12 : 0), minute);
}

/// A time said without AM or PM: 1 to 11 is PM, 12 is noon, 0 and 13 to
/// 23 are as written.
ClockTime? _noHalf(String hourText, String? minuteText) {
  final hour = int.parse(hourText);
  final minute = minuteText == null ? 0 : int.parse(minuteText);
  if (hour > 23 || minute > 59) return null;
  return ClockTime(hour >= 1 && hour <= 11 ? hour + 12 : hour, minute);
}
