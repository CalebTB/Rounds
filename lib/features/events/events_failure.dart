/// Why reading, saving or answering an event didn't work, in words a screen
/// can say.
enum EventsProblem {
  /// No such event the caller can read or change (RD007, or a row the
  /// access rules hide or refuse, 42501): it isn't in their group, or they
  /// aren't its host.
  notFound,

  /// The caller isn't an active member of that group (RD006).
  notAMember,

  /// The server refused a value (23514): a name empty once trimmed or too
  /// long, a place, address or note too long, or a start that is both or
  /// neither a moment and a day.
  refused,

  /// Anything else, no connection and not signed in (RD001) included.
  unreachable,
}

/// A read, save or answer that didn't work.
class EventsFailure implements Exception {
  const EventsFailure(this.problem);

  final EventsProblem problem;

  @override
  String toString() => 'EventsFailure(${problem.name})';
}

/// The problem a server error code means. The code is the SQLSTATE the
/// server raised, which PostgREST passes on as the error's code (the
/// migration's header lists them). Only the code is read, never the
/// message.
EventsProblem eventsProblemForCode(String? code) => switch (code) {
  'RD006' => EventsProblem.notAMember,
  'RD007' || '42501' => EventsProblem.notFound,
  '23514' => EventsProblem.refused,
  _ => EventsProblem.unreachable,
};
