import 'package:flutter/foundation.dart';

import '../navigation/app_routes.dart';
import 'push_kind.dart';

/// What a push or a row of the bell's list is about, and so where tapping
/// it goes ("Tapping a push opens what it is about").
@immutable
class PushTarget {
  const PushTarget({required this.kind, required this.eventId});

  final PushKind kind;
  final String eventId;

  /// The target in a push's data: `kind` and `event_id`, as `send-push`
  /// writes them. Null when either is missing or the kind is unknown.
  static PushTarget? fromData(Map<String, Object?> data) {
    final kind = PushKind.fromServer(data[kindKey] as String?);
    final eventId = data[eventIdKey];
    if (kind == null || eventId is! String || eventId.isEmpty) return null;
    return PushTarget(kind: kind, eventId: eventId);
  }

  /// The names of the push data's fields, shared with `send-push`.
  static const kindKey = 'kind';
  static const eventIdKey = 'event_id';
  static const notificationIdKey = 'notification_id';

  /// Where it opens, inside the Home tab, keeping the tab bar: the event's
  /// Secret Santa for a Secret Santa kind, otherwise the event page.
  String get location => kind.isSanta
      ? AppRoutes.santaOn(AppRoutes.home, eventId)
      : AppRoutes.eventOn(AppRoutes.home, eventId);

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
