import 'poll_draft.dart';

/// Date polls' writes: making one, voting, and the host's pick (Sprint 7).
/// Only this knows the server functions behind them. A poll is read as an
/// event, with its days and votes in `EventDetail.poll`, through
/// `EventsRepository`; the host's More menu cancels one through
/// `EventsRepository.cancel`.
///
/// Signed out, every method throws notFound (`EventsFailure`).
abstract interface class PollsRepository {
  /// Makes the poll in [groupId], the selected group, an event with the caller as its
  /// host and no day yet, offering [draft]'s days. The server joins each day with
  /// the draft's time in [zoneName] (the phone's IANA zone)
  /// to store an exact moment, and marks the host Can on every day
  /// (decision 1). Every member but the host is told. Returns its id.
  ///
  /// [eventId] is the id the phone picked, as `EventsRepository.create`
  /// takes it: sent again after a send that seemed to fail, it names the
  /// same poll.
  ///
  /// Throws an [EventsFailure]: notAMember (not in [groupId]), refused (a name
  /// empty or too long, too few or too many days, a day twice, no zone, a
  /// text too long), dayPassed (a day already over in [zoneName]),
  /// idTaken, notFound (signed out) or unreachable.
  Future<String> createPoll(
    PollDraft draft, {
    required String groupId,
    required String zoneName,
    required String eventId,
  });

  /// Saves the caller's vote on one day: [available] true for Can, false
  /// for Can't, made or changed. Anyone in the group, the host included,
  /// can change theirs until the host picks.
  ///
  /// Throws an [EventsFailure]: notFound (a day the caller can't see),
  /// pollClosed (picked), cancelled, or unreachable.
  Future<void> vote(String optionId, {required bool available});

  /// The host picks [optionId]'s day: the poll becomes a normal event on
  /// that day, everyone who said Can is marked Going, everyone else is left
  /// to reply, and everyone is told the day.
  ///
  /// Picking the day it already has succeeds and changes nothing, so a
  /// retried send is safe. A day counts as still to come until it ends in
  /// the event's zone: today can be picked after its time has gone by.
  ///
  /// Throws an [EventsFailure]: notFound (not the host, or no such poll the
  /// caller can see), pollClosed (another day already picked), cancelled,
  /// dayPassed (that day is already over), or unreachable.
  Future<void> pick(String eventId, String optionId);
}
