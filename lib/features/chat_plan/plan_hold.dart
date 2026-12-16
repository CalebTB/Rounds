import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_hold_actions.dart';
import '../chat/chat_room.dart';
import '../chat/chat_thread_controller.dart';
import '../events/event.dart';
import '../events/events_providers.dart';
import 'plan_action_look.dart';
import 'plan_landings.dart';
import 'plan_reader.dart';
import 'plan_starter.dart';

/// Whether a plan action's form is built (`PlanStarter.ready`): the hold
/// menu offers only those. Tests that draw the whole group override it.
final planReadyProvider = Provider<bool Function(PlanAction action)>(
  (ref) => PlanStarter.ready,
);

/// The hold menu's plan group (Chat piece 4, Builds 1; V2ChatHoldPlan):
/// which actions a held message offers, and what tapping one does.
abstract final class PlanHold {
  /// The actions a sent text message offers, in the menu's order.
  ///
  /// - An event's chat offers Add to bring list (while its bring list is
  ///   on) and Split it (on your [own] message only): it stays about its
  ///   own event, so a new plan starts in the crew chat (Caleb, Dec 15).
  ///   With its [event] not read yet, it offers nothing.
  /// - A crew chat offers Make an event and Start a date poll: it has no
  ///   event for a bring list or a cost.
  /// - A cancelled event's chat, or a phone that is offline, offers none.
  ///
  /// Only actions whose form is [ready] show.
  static List<PlanAction> offers({
    required ChatRoom room,
    required bool own,
    required bool online,
    required Event? event,
    required bool Function(PlanAction action) ready,
  }) {
    if (!online) return const [];
    final List<PlanAction> all;
    switch (room) {
      case GroupChatRoom():
        all = const [PlanAction.event, PlanAction.poll];
      case EventChatRoom():
        if (event == null || event.isCancelled) return const [];
        all = [
          if (event.bringListOn) PlanAction.bring,
          if (own) PlanAction.split,
        ];
    }
    return [
      for (final action in all)
        if (ready(action)) action,
    ];
  }

  /// The plan group for [source]'s message, held over [context]'s chat:
  /// one item for each action it [offers], each opening its form filled
  /// in from the message (`startPlan`).
  static List<ChatHoldItem> items(BuildContext context, PlanSource source) {
    final container = ProviderScope.containerOf(context, listen: false);
    final room = source.room;
    final eventId = room.eventId;
    final actions = offers(
      room: room,
      own: source.own,
      online: container.read(isOnlineProvider).value ?? true,
      event: eventId == null
          ? null
          : container.read(eventDetailProvider(eventId)).value?.event,
      ready: container.read(planReadyProvider),
    );
    final words = AppLocalizations.of(context);
    return [
      for (final action in actions)
        (
          label: action.label(words),
          icon: action.icon,
          onTap: () => unawaited(startPlan(context, action, source)),
        ),
    ];
  }
}

/// Opens [action]'s form for [source], filled in from what the plan reader
/// finds in its words (Chat piece 4, Builds 3 to 6). Nothing is made
/// without a tap there. Once something is, it lands in the chat (Motion
/// 45, `PlanLandings`) and the thread reads again, so its grey line shows
/// under the message. Backing out leaves no trace.
///
/// The hold menu starts plans here; piece 6's chips may too.
Future<bool> startPlan(
  BuildContext context,
  PlanAction action,
  PlanSource source,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final reading = PlanReader.read(
    source.text,
    container.read(clockProvider).now(),
    container.read(phoneTimeZoneProvider),
  );
  final made = await PlanStarter.start(context, action, source, reading);
  if (!made) return false;
  container.read(planLandingsProvider).land(source.messageId);
  await container.read(chatThreadProvider(source.room).notifier).heard();
  return true;
}
