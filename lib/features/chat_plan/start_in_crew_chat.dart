import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../chat/chat_line.dart';
import '../event_form/event_from_crew_chat.dart';
import '../poll_form/poll_from_crew_chat.dart';
import 'chat_plan_providers.dart';
import 'made_marker.dart';

/// Make an event and Start a date poll in the crew chat's + (Caleb, Dec
/// 16, 2026; V2ChatAddMenu, Crew chat): opens New event or Start a poll
/// for [groupId], as usual and with no banner. Sending makes it with its
/// own function (`create_event`, `create_poll`), the sender hosting; then
/// `mark_made_in_crew_chat` writes its line, which shows as its live card
/// at the bottom of the chat (`MadeCard`). Cancel makes nothing and writes
/// nothing.
///
/// [made] is [ChatMade.event] or [ChatMade.poll]. True once it is made,
/// whether or not its line could be written yet ([MadeMarker] tries
/// again on its own).
Future<bool> startInCrewChat(
  BuildContext context, {
  required String groupId,
  required ChatMade made,
  MadeMarker? marker,
}) async {
  assert(made == ChatMade.event || made == ChatMade.poll, 'event or poll');
  final container = ProviderScope.containerOf(context);
  final eventId = await GoRouter.of(context).push<String>(
    made == ChatMade.poll ? AppRoutes.newPoll : AppRoutes.newEvent,
    extra: made == ChatMade.poll
        ? PollFromCrewChat(groupId)
        : EventFromCrewChat(groupId),
  );
  if (eventId == null) return false;
  await (marker ?? MadeMarker(container.read(chatPlanRepositoryProvider)))
      .markInCrewChat(groupId: groupId, made: made, madeId: eventId);
  return true;
}
