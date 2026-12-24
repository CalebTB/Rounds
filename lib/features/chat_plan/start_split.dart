import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../chat/chat_line.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../events/event_detail.dart';
import '../events/events_providers.dart';
import '../events/rsvp_response.dart';
import '../expense_form/expense_event_choice.dart';
import '../one_offs/one_off_crew.dart';
import '../split/came_person.dart';
import '../split/split_from_message.dart';
import 'chat_plan_providers.dart';
import 'made_marker.dart';
import 'plan_reads.dart';
import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Split it (Chat piece 4, Builds 4): opens money-1's Split the cost
/// (V2ExpenseFromChat) with the banner quoting your message, what it was
/// for and the total filled in, you as the one who paid, and the people:
/// "Going · 8" before the event's day ends, "Who came · 8" after. Both
/// are the group's members Going, as Add expense picks them, read again as
/// it opens, so someone who answered while the chat was open is in.
///
/// Splitting adds one cost exactly as money-1's split does
/// (`add_expense`, so `expense_new` goes out as usual); then
/// `mark_made_from_message` writes its line ([MadeMarker]). Cancel makes
/// nothing and writes nothing. It opens only on your own message in an
/// event's chat, and nothing when the event can't be read or takes no
/// costs (cancelled, or a date poll still open).
class StartSplit implements PlanStart {
  const StartSplit({this.marker});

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
    final eventId = source.room.eventId;
    if (eventId == null || !source.own) return false;
    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    final me = container.read(currentPersonProvider)?.id;
    if (me == null) return false;
    final detail = await readAgain(container, eventDetailProvider(eventId));
    if (detail == null || !ExpenseEventChoice.takesCosts(detail.event)) {
      return false;
    }
    final groupId = detail.event.groupId;
    final crew = await readAgain(
      container,
      groupId == null
          ? oneOffAccountsCrewProvider(eventId)
          : crewGroupProvider(groupId),
    );
    if (crew == null) return false;
    final limits = await readOnce(container, moneyLimitsProvider.future);
    final now = container.read(clockProvider).now();
    final expenseId = await router.push<String>(
      AppRoutes.split(
        eventId,
        amountCents: reading.amountCents,
        note: cutTo(reading.name, limits?.noteMaxLength),
      ),
      extra: SplitFromMessage(
        text: source.text,
        people: _people(detail, crew, me),
        going: !detail.event.isPastAt(now),
      ),
    );
    if (expenseId == null) return false;
    await (marker ?? MadeMarker(container.read(chatPlanRepositoryProvider)))
        .mark(
          messageId: source.messageId,
          made: ChatMade.cost,
          madeId: expenseId,
        );
    return true;
  }

  /// You first, as the one who paid, then the members Going in the order
  /// they answered. Guests and anyone who left aren't counted.
  static List<CamePerson> _people(
    EventDetail detail,
    CrewGroup crew,
    String me,
  ) => [
    CamePerson(id: me, name: crew.member(me)?.firstName ?? '', isHost: true),
    for (final id in detail.idsAnswering(RsvpResponse.going))
      if (id != me)
        if (crew.member(id) case final member?)
          CamePerson(id: id, name: member.firstName, isHost: false),
  ];
}
