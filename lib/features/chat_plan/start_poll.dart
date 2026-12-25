import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../chat/chat_line.dart';
import '../poll_form/poll_from_message.dart';
import 'chat_plan_providers.dart';
import 'made_marker.dart';
import 'plan_audience.dart';
import 'plan_reads.dart';
import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Start a date poll (Chat piece 4, Builds 6): opens Find a date
/// (V2PollFromChat) with the message's banner, its name, and the days it
/// names as day tiles, which can still be removed or added to, for the
/// chat's group. With no days in it, the tiles are empty.
///
/// Sending makes the poll as Find a date does (`create_poll`); then
/// `mark_made_from_message` writes its line ([MadeMarker]). Cancel makes
/// nothing and writes nothing. When the chat's event can't be read, or is
/// a one-off with no group, it opens nothing.
class StartPoll implements PlanStart {
  const StartPoll({this.marker});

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
      AppRoutes.newPoll,
      extra: PollFromMessage(
        text: source.text,
        authorName: source.authorName,
        groupId: audience.groupId,
        name: cutTo(reading.name, limits?.title),
        days: reading.days,
        time: reading.time,
      ),
    );
    if (eventId == null) return false;
    await (marker ?? MadeMarker(container.read(chatPlanRepositoryProvider)))
        .mark(
          messageId: source.messageId,
          made: ChatMade.poll,
          madeId: eventId,
        );
    return true;
  }
}
