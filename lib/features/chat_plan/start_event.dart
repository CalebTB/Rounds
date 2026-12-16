import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../chat/chat_line.dart';
import '../event_form/event_from_message.dart';
import 'chat_plan_providers.dart';
import 'made_marker.dart';
import 'plan_audience.dart';
import 'plan_reads.dart';
import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Make an event (Chat piece 4, Builds 5): opens New event
/// (V2CreateFromChat) with the message's banner, its name, its day and its
/// time, for the chat's group, and in an event's chat that event's circle.
/// With no day or time in the message, only the name is filled in. With
/// several days, the earliest is, and the person can pick another.
///
/// Sending makes the event as New event does (`create_event`), with the
/// sender as host; then `mark_made_from_message` writes its line
/// ([MadeMarker]). Cancel makes nothing and writes nothing. When the
/// chat's event can't be read, or is a one-off with no group, it opens
/// nothing.
class StartEvent implements PlanStart {
  const StartEvent({this.marker});

  /// Writes the line, or null for the app's own.
  final MadeMarker? marker;

  @override
  bool get ready => true;

  @override
  Future<bool> start(
    BuildContext context,
    PlanSource source,
    PlanReading reading,
  ) async {
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final audience = await planAudienceOf(container, source.room);
    if (audience == null) return false;
    final limits = await readOnce(container, eventLimitsProvider.future);
    final eventId = await router.push<String>(
      AppRoutes.newEvent,
      extra: EventFromMessage(
        text: source.text,
        authorName: source.authorName,
        groupId: audience.groupId,
        circleId: audience.circleId,
        name: cutTo(reading.name, limits?.title),
        day: reading.days.firstOrNull,
        time: reading.time,
      ),
    );
    if (eventId == null) return false;
    await (marker ?? MadeMarker(container.read(chatPlanRepositoryProvider)))
        .mark(
          messageId: source.messageId,
          made: ChatMade.event,
          madeId: eventId,
        );
    return true;
  }
}
