/// Why adding a photo to an event didn't work, in words a screen can say.
enum EventPhotoFailureKind {
  /// No answer from the server: no connection, or the request failed on
  /// its way.
  offline,

  /// The event's group doesn't have Rounds+, or the event is a one-off,
  /// which has no group (RD100). Also when the pass ran out on the way.
  needsPlus,

  /// The event holds as many photos as one event can (RD101).
  full,

  /// The event was cancelled (RD015).
  cancelled,

  /// No such event or photo that this person can see (RD007, RD102), or
  /// nobody is signed in (RD001).
  notFound,

  /// Removing a photo that isn't theirs to remove (RD104), or setting the
  /// cover of an event they don't host (RD056).
  notYours,

  /// Too many photos started this hour, or too many still uploading to
  /// this event (RD047).
  tooMany,

  /// The place kept for the photo can't be used: its id is a removed
  /// photo's (23505), or Storage wouldn't take its file (403), as when the
  /// place ran out after a day or the group's pass ended. The queue starts
  /// such a photo once more under a fresh id, and the server then says why
  /// if it still can't go.
  placeLost,

  /// The phone couldn't read the photo it was given.
  unreadable,

  /// The server refused it for any other reason: a file that never
  /// arrived (RD103), a size out of range (23514), or anything else.
  refused,
}

/// Adding or removing an event's photo that didn't work.
class EventPhotoFailure implements Exception {
  const EventPhotoFailure(this.kind);

  final EventPhotoFailureKind kind;

  @override
  String toString() => 'EventPhotoFailure(${kind.name})';
}

/// The failure a server error code means. The code is the SQLSTATE the
/// server raised, which PostgREST passes on as the error's code (the
/// `event_photos` migration's header lists them). Only the code is read,
/// never the message.
EventPhotoFailureKind eventPhotoFailureKindForCode(String? code) =>
    switch (code) {
      'RD100' => EventPhotoFailureKind.needsPlus,
      'RD101' => EventPhotoFailureKind.full,
      'RD015' => EventPhotoFailureKind.cancelled,
      'RD001' || 'RD007' || 'RD102' => EventPhotoFailureKind.notFound,
      'RD104' || 'RD056' => EventPhotoFailureKind.notYours,
      'RD047' => EventPhotoFailureKind.tooMany,
      '23505' => EventPhotoFailureKind.placeLost,
      _ => EventPhotoFailureKind.refused,
    };
