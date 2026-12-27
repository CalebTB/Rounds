import 'package:flutter/foundation.dart';

import '../../events/event.dart';
import '../data/photos_pass.dart';

/// Whether an event has a Photos page beside its Details, and what this
/// person may do there, from the group's Rounds+ (`PhotosPass`). It only
/// says what to show: the server checks again when a photo is added.
@immutable
class EventPhotosAccess {
  const EventPhotosAccess._({
    this.canAdd = false,
    this.lapsed = false,
    this.endedAt,
  });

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
  /// - A group that has never had Rounds+ has no Photos page, on any
  ///   event, and nothing says so (hidden-1; Caleb, Dec 27, 2026).
  /// - Once Rounds+ has ended the photos stay: the page shows wherever
  ///   there are some, and nowhere else.
  ///
  /// [photoCount] is null while the photos haven't been read.
  static EventPhotosAccess? of({
    required Event event,
    required PhotosPass? pass,
    required int? photoCount,
  }) {
    if (event.groupId == null || pass == null) return null;
    final some = (photoCount ?? 0) > 0;
    switch (pass.state) {
      case PhotosPassState.on:
        if (event.isCancelled && !some) return null;
        return EventPhotosAccess._(canAdd: !event.isCancelled);
      case PhotosPassState.lapsed:
        if (!some) return null;
        return EventPhotosAccess._(lapsed: true, endedAt: pass.endedAt);
      case PhotosPassState.never:
        return null;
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
      other.canAdd == canAdd &&
      other.lapsed == lapsed &&
      other.endedAt == endedAt;

  @override
  int get hashCode => Object.hash(canAdd, lapsed, endedAt);
}
