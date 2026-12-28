import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../crew/crew_group.dart';
import '../../crew/crew_providers.dart';
import '../../events/event.dart';
import '../../events/events_providers.dart';
import '../data/event_photo.dart';

/// Who is looking at an event's open photo and who is around it: enough
/// to name who added a photo and to say who may remove it.
///
/// The server decides who may remove (`remove_event_photo`); this only
/// decides what the menu offers. Until the event and its group have been
/// read it offers the least: Remove on the person's own photos only.
@immutable
class PhotoPeople {
  const PhotoPeople({required this.me, this.event, this.group});

  /// Reads them for the event [eventId], and keeps watching.
  factory PhotoPeople.watch(WidgetRef ref, String eventId) {
    final event = ref.watch(eventDetailProvider(eventId)).value?.event;
    final groupId = event?.groupId;
    return PhotoPeople(
      me: ref.watch(currentPersonProvider)?.id,
      event: event,
      group: groupId == null
          ? null
          : ref.watch(crewGroupProvider(groupId)).value,
    );
  }

  /// The signed-in person's id.
  final String? me;
  final Event? event;
  final CrewGroup? group;

  bool isMine(EventPhoto photo) => me != null && photo.userId == me;

  /// Whoever added it, the event's host and the group's owner may remove
  /// a photo (the photos plan, Decided).
  bool canRemove(EventPhoto photo) =>
      isMine(photo) ||
      (me != null &&
          ((event?.isHostedBy(me) ?? false) || group?.ownerId == me));

  /// Its host sets the event's cover, on a group's event that is on
  /// (photos-2). A one-off has no cover.
  bool get canSetCover {
    final event = this.event;
    return me != null &&
        event != null &&
        event.groupId != null &&
        !event.isCancelled &&
        event.isHostedBy(me);
  }

  /// Anyone may report a photo that isn't theirs.
  bool canReport(EventPhoto photo) => !isMine(photo);

  /// The first name of whoever added [photo], or null once they have left
  /// the group, or while it isn't read yet.
  String? nameOf(EventPhoto photo) => group?.member(photo.userId)?.firstName;
}
