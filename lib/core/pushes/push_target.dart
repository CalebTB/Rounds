import 'package:flutter/foundation.dart';

import '../navigation/app_routes.dart';
import 'push_kind.dart';

/// What a push or a row of the bell's list is about, and so where tapping
/// it goes ("Tapping a push opens what it is about").
@immutable
class PushTarget {
  const PushTarget({required this.kind, this.eventId})
    : assert(eventId != null || kind == PushKind.birthday);

  final PushKind kind;

  /// The event it is about; null only for a kind about no event, a
  /// birthday (`PushKind.aboutEvent`).
  final String? eventId;

  /// The target in a push's data: `kind` and `event_id`, as `send-push`
  /// writes them. Null when the kind is unknown, or the event is missing
  /// for a kind about an event.
  static PushTarget? fromData(Map<String, Object?> data) {
    final kind = PushKind.fromServer(data[kindKey] as String?);
    if (kind == null) return null;
    if (!kind.aboutEvent) return PushTarget(kind: kind);
    final eventId = data[eventIdKey];
    if (eventId is! String || eventId.isEmpty) return null;
    return PushTarget(kind: kind, eventId: eventId);
  }

  /// The names of the push data's fields, shared with `send-push`.
  static const kindKey = 'kind';
  static const eventIdKey = 'event_id';
  static const notificationIdKey = 'notification_id';

  /// Where it opens: a birthday, the Crew tab, where the birthdays are
  /// (Sprint 8); a chat message, the event's chat over the Home tab, with
  /// no tab bar (Sprint 9); otherwise, inside the Home tab, keeping the tab
  /// bar, the event's Secret Santa for a Secret Santa kind, or the event
  /// page.
  String get location {
    final event = eventId;
    if (event == null) return AppRoutes.crew;
    if (kind == PushKind.chatMessage) {
      return AppRoutes.chatOn(AppRoutes.home, event);
    }
    return kind.isSanta
        ? AppRoutes.santaOn(AppRoutes.home, event)
        : AppRoutes.eventOn(AppRoutes.home, event);
  }

  /// Whether [location] is a tab of its own, to go to rather than push
  /// over the screen the tap came from.
  bool get opensTab => eventId == null;

  @override
  bool operator ==(Object other) =>
      other is PushTarget && other.kind == kind && other.eventId == eventId;

  @override
  int get hashCode => Object.hash(kind, eventId);

  @override
  String toString() => 'PushTarget(${kind.serverName}, $eventId)';
}

/// A push that came in while the app is open: what it is about, and the
/// words the phone would have shown, for the in-app banner (Motion 9).
///
/// Two pushes are the same only with the same [notificationId], the bell
/// list's row the push was sent for: two alike pushes about one event are
/// still two arrivals, and each rings the bell.
@immutable
class PushArrival {
  const PushArrival({
    required this.target,
    this.notificationId,
    this.title,
    this.body,
  });

  final PushTarget target;

  /// The `notifications` row's id, from the push's data
  /// ([PushTarget.notificationIdKey]); null when the push didn't carry one.
  final String? notificationId;
  final String? title;
  final String? body;

  @override
  bool operator ==(Object other) =>
      other is PushArrival &&
      other.target == target &&
      other.notificationId == notificationId &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(target, notificationId, title, body);
}
