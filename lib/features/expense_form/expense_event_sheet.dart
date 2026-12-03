import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart' show SemanticsRole;
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../events/events_providers.dart';
import 'expense_event_choice.dart';
import 'expense_event_row.dart';
import 'expense_event_words.dart';
import 'expense_form_providers.dart';

/// Opens Which event? over Add expense (MvpExpenseEvent): "The cost is
/// split between the members who are going.", then the group's events a
/// cost can go on (`expenseEventChoicesProvider`), the one already picked
/// ([pickedId]) ticked. Completes with the event tapped, or null when it
/// was closed.
Future<ExpenseEventChoice?> pickExpenseEvent(
  BuildContext context, {
  required String groupId,
  String? pickedId,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<ExpenseEventChoice>(
    context: context,
    title: strings.expenseFormEventSheetTitle,
    subtitle: strings.expenseFormEventSheetNote,
    builder: (_) => ExpenseEventList(groupId: groupId, pickedId: pickedId),
  );
}

/// The sheet's events, as tiles `space-1` apart; skeleton rows while they
/// load; a line and Try again when they couldn't be read; and a line when
/// the group has none a cost can go on.
class ExpenseEventList extends ConsumerWidget {
  const ExpenseEventList({super.key, required this.groupId, this.pickedId});

  final String groupId;
  final String? pickedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final load = ref.watch(expenseEventChoicesProvider(groupId));
    final choices = load.value;
    final line = AppTextStyles.callout.copyWith(color: c.textMuted);
    if (choices == null && load.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space4,
        children: [
          Text(strings.expenseFormEventSheetFailed, style: line),
          AppButton(
            label: strings.expenseFormEventSheetRetry,
            size: AppButtonSize.medium,
            tone: AppButtonTone.secondary,
            onPressed: () => ref
              ..invalidate(upcomingEventsProvider(groupId))
              ..invalidate(pastEventsProvider(groupId))
              ..invalidate(crewGroupProvider(groupId))
              ..invalidate(expenseEventChoicesProvider(groupId)),
          ),
        ],
      );
    }
    if (choices == null) {
      return const SkeletonList(avatars: false);
    }
    if (choices.isEmpty) {
      return Text(strings.expenseFormEventSheetEmpty, style: line);
    }
    final today = PhoneToday.of(
      ref.watch(clockProvider),
      ref.watch(phoneTimeZoneProvider),
    ).day;
    // MaterialLocalizations counts from Sunday, 0; DateTime from Monday, 1.
    final firstDay = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final firstWeekday = firstDay == 0 ? DateTime.sunday : firstDay;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          for (var i = 0; i < choices.length; i++)
            ExpenseEventRow(
              key: ValueKey(choices[i].id),
              choice: choices[i],
              line: expenseEventLine(
                strings,
                choices[i],
                today: today,
                firstWeekday: firstWeekday,
              ),
              today: today,
              picked: choices[i].id == pickedId,
              first: i == 0,
              last: i == choices.length - 1,
              onTap: () => Navigator.of(context).pop(choices[i]),
            ),
        ],
      ),
    );
  }
}
