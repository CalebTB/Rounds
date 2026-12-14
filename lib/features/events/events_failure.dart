/// Why reading, saving or answering an event didn't work, in words a screen
/// can say.
///
/// Signed out is [notFound], in every method. Without a session the grants
/// refuse all three tables and both server functions with 42501, the same
/// code the access rules give a signed-in person outside the group, and the
/// code alone can't tell the two apart; RD001, not signed in, reads the
/// same. The app never asks signed out: sign-in comes first.
enum EventsProblem {
  /// No such event the caller can read or change (RD007, or a row the
  /// access rules hide or refuse, 42501): it isn't in their group, they
  /// aren't its host, or nobody is signed in (RD001).
  notFound,

  /// The caller isn't an active member of that group (RD006).
  notAMember,

  /// The server refused a value (23514): a name empty once trimmed or too
  /// long, a place, address or note too long, or a start that is both or
  /// neither a moment and a day.
  refused,

  /// The id the phone picked for a new event is another event's (RD008):
  /// only two phones drawing the same random id could cause it. Sending
  /// again with a fresh id makes the event.
  idTaken,

  /// The event is cancelled (RD015), so an answer, an edit or a Secret
  /// Santa step on it is refused.
  cancelled,

  /// Its Secret Santa names are drawn (RD009): it can't be cancelled, and
  /// its Secret Santa can't be turned off (Sprint 5, decision 3).
  alreadyDrawn,

  /// The event is still a date poll (RD018): it has no day, so an answer,
  /// an edit, a Secret Santa step or an RSVP nudge on it is refused until
  /// its host picks one (Sprint 7).
  polling,

  /// The poll's day is already picked (RD019): a vote, or picking a
  /// different day, is refused.
  pollClosed,

  /// A day already over in the poll's zone (RD020): offered when making a
  /// poll, or picked by the host.
  dayPassed,

  /// The headcount is already an event (RD065, `headcount_to_event`; Chat
  /// piece 2): someone made it first.
  alreadyAnEvent,

  /// The headcount was closed by whoever asked (RD067).
  headcountClosed,

  /// Nobody in the group says In any more (RD070).
  nobodyIn,

  /// Anything else, no connection included.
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
  'RD007' || '42501' || 'RD001' || 'RD049' => EventsProblem.notFound,
  'RD008' => EventsProblem.idTaken,
  'RD009' => EventsProblem.alreadyDrawn,
  'RD015' => EventsProblem.cancelled,
  'RD018' => EventsProblem.polling,
  'RD019' => EventsProblem.pollClosed,
  'RD020' => EventsProblem.dayPassed,
  'RD065' => EventsProblem.alreadyAnEvent,
  'RD066' => EventsProblem.notFound,
  'RD067' => EventsProblem.headcountClosed,
  'RD070' => EventsProblem.nobodyIn,
  '23514' => EventsProblem.refused,
  _ => EventsProblem.unreachable,
};
