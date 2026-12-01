import 'inbox_item.dart';

/// The events among those asked about that still wait on the caller: an
/// RSVP for each in [rsvp], a Secret Santa answer for each in [santa], a
/// vote for each date poll in [poll].
typedef Unanswered = ({Set<String> rsvp, Set<String> santa, Set<String> poll});

/// The bell's list: the signed-in person's notifications, when they last
/// opened it, and whether they still owe an answer to what a row asks.
/// Only this knows the table and the server functions behind them.
///
/// Each person reads only their own rows, and only about events in a group
/// they are still in.
abstract interface class InboxRepository {
  /// How many rows the list reads at most, and so the most the bell's
  /// label counts: the newest this many.
  static const listLimit = 50;

  /// The caller's newest rows, newest first, at most [limit]. Rows of a
  /// kind this build doesn't know, such as a later sprint's, and rows that
  /// can't be read are left out.
  ///
  /// Throws an [InboxFailure]: signedOut or unreachable.
  Future<List<InboxItem>> recent({int limit = listLimit});

  /// Marks the list opened now, and returns when it was last opened before
  /// this, or null if never: what splits the opening list into New and
  /// Earlier, while the bell's dot clears.
  ///
  /// Throws an [InboxFailure]: signedOut, noProfile or unreachable.
  Future<DateTime?> markSeen();

  /// How many of the caller's newest [limit] rows came after they last
  /// opened the list: the bell's dot and its label.
  ///
  /// Throws an [InboxFailure]: signedOut or unreachable.
  Future<int> newCount({int limit = listLimit});

  /// Which of [rsvpEvents] still wait on [personId]'s RSVP, and which of
  /// [santaEvents] on their Secret Santa answer: they haven't answered, and
  /// the event is still on, not cancelled or over at [now]. A Secret Santa
  /// also waits only until names are drawn. Which of [pollEvents] still
  /// wait on their vote: a date poll still open, before its pick and not
  /// cancelled, where they haven't voted on any day (Sprint 7). Events the
  /// caller can't see wait on nothing.
  ///
  /// Throws an [InboxFailure]: signedOut or unreachable.
  Future<Unanswered> unanswered({
    required String personId,
    required Set<String> rsvpEvents,
    required Set<String> santaEvents,
    Set<String> pollEvents = const {},
    required DateTime now,
  });
}
