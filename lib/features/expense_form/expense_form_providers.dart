import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock/time_zone_provider.dart';
import '../../core/state/no_retry.dart';
import '../crew/crew_providers.dart';
import '../events/events_providers.dart';
import 'expense_event_choice.dart';

/// The events of a group a cost can go on, by the group's id: Add
/// expense's Which event? sheet (MvpExpenseEvent). Those still to come,
/// soonest first, then the past ones, newest first; never a cancelled one
/// or an open poll (`ExpenseEventChoice.takesCosts`). Read from the events
/// repository's lists, with the group's active members for who is going.
final expenseEventChoicesProvider = FutureProvider.autoDispose
    .family<List<ExpenseEventChoice>, String>((ref, groupId) async {
      final zone = ref.watch(phoneTimeZoneProvider);
      final (upcoming, past, crew) = await (
        ref.watch(upcomingEventsProvider(groupId).future),
        ref.watch(pastEventsProvider(groupId).future),
        ref.watch(crewGroupProvider(groupId).future),
      ).wait;
      return [
        for (final summary in upcoming)
          if (ExpenseEventChoice.takesCosts(summary.event))
            ExpenseEventChoice.ofSummary(summary, crew, zone, past: false),
        for (final summary in past)
          if (ExpenseEventChoice.takesCosts(summary.event))
            ExpenseEventChoice.ofSummary(summary, crew, zone, past: true),
      ];
    }, retry: noAutomaticRetry);
