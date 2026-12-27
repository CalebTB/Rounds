import 'package:flutter/foundation.dart';

import '../../events/event.dart';
import '../data/photos_pass.dart';

/// What an event's Photos page is.
enum EventPhotosKind {
  /// The event's photos (V2PhotosAll and its states).
  photos,

  /// The page that offers Rounds+ (V2PhotosLocked).
  locked,
}

/// Whether an event has a Photos page beside its Details, what that page
/// is and what this person may do there, from the group's Rounds+
/// (`PhotosPass`). It only says what to show: the server checks again when
/// a photo is added.
@immutable
class EventPhotosAccess {
  const EventPhotosAccess._({
    required this.groupId,
    required this.page,
    this.canAdd = false,
    this.lapsed = false,
    this.endedAt,
  });

  /// Whose Rounds+ it is.
  final String groupId;
  final EventPhotosKind page;

  /// Whether photos can be added: the group has Rounds+ and the event
  /// isn't cancelled.
  final bool canAdd;

  /// Whether the group's Rounds+ has ended, and when: the photos stay,
  /// under a line saying so (V2PhotosLapsed).
  final bool lapsed;
  final DateTime? endedAt;

  /// The Photos page [event] has, or null when it has only its Details.
  ///
  /// - A one-off has no group, so no photos (photos-1, Decided 11).
  /// - With Rounds+ every event has the page, a date poll included, so
  ///   photos can go up before, during and after. A cancelled one keeps
  ///   it only while it has photos, and takes no more.
  /// - A group that has never had Rounds+ sees the locked page on its
  ///   [past] events and nothing new on the others: "a free group's
  ///   upcoming event looks as it does today".
  /// - Once Rounds+ has ended the photos stay: the page shows wherever
  ///   there are some, and a past event with none offers Rounds+ again.
  ///
  /// [photoCount] is null while the photos haven't been read.
  static EventPhotosAccess? of({
    required Event event,
    required bool past,
    required PhotosPass? pass,
    required int? photoCount,
  }) {
    final groupId = event.groupId;
    if (groupId == null || pass == null) return null;
    final some = (photoCount ?? 0) > 0;
    switch (pass.state) {
      case PhotosPassState.on:
        if (event.isCancelled && !some) return null;
        return EventPhotosAccess._(
          groupId: groupId,
          page: EventPhotosKind.photos,
          canAdd: !event.isCancelled,
        );
      case PhotosPassState.lapsed:
        if (some) {
          return EventPhotosAccess._(
            groupId: groupId,
            page: EventPhotosKind.photos,
            lapsed: true,
            endedAt: pass.endedAt,
          );
        }
        if (!past) return null;
        return EventPhotosAccess._(
          groupId: groupId,
          page: EventPhotosKind.locked,
        );
      case PhotosPassState.never:
        if (!past) return null;
        return EventPhotosAccess._(
          groupId: groupId,
          page: EventPhotosKind.locked,
        );
    }
  }

  /// Whether the photos must be read before [of] can say: only their
  /// number decides it.
  static bool needsCount({required Event event, required PhotosPass? pass}) =>
      switch (pass?.state) {
        PhotosPassState.on => event.isCancelled,
        PhotosPassState.lapsed => true,
        PhotosPassState.never || null => false,
      };

  @override
  bool operator ==(Object other) =>
      other is EventPhotosAccess &&
      other.groupId == groupId &&
      other.page == page &&
      other.canAdd == canAdd &&
      other.lapsed == lapsed &&
      other.endedAt == endedAt;

  @override
  int get hashCode => Object.hash(groupId, page, canAdd, lapsed, endedAt);
}
