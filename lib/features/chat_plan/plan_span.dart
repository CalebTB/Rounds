/// A stretch of a message the plan reader took a part from, by character:
/// [start] inclusive, [end] exclusive. The name is what's left of the
/// message once these are taken out.
typedef PlanSpan = ({int start, int end});

/// Whether [a] and [b] share any character.
bool spansOverlap(PlanSpan a, PlanSpan b) => a.start < b.end && b.start < a.end;

/// Whether [at] falls inside any of [spans].
bool insideAny(int at, Iterable<PlanSpan> spans) =>
    spans.any((span) => at >= span.start && at < span.end);

/// The span a regular expression [match] covers.
PlanSpan spanOf(Match match) => (start: match.start, end: match.end);

/// A part the reader found, with the span it came from.
typedef Found<T> = ({T value, PlanSpan span});
