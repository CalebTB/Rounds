import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before the host sets the day (MvpPollPick, Confirm the day): "Set
/// it for Saturday, Dec 5?", [day] on this phone's calendar; [line], who
/// is marked Going and who is asked to reply (`PollWords.pollPickLine`), in
/// `callout` and `text-muted`; then, `space-4` under it, Set the date in
/// `plum` over a ghost Not yet, `space-2` apart. Like every sheet it has
/// the close button too, which the board leaves off (Sprint 0's sheets).
///
/// Completes with true for Set the date; false for Not yet or any other
/// way out of the sheet.
Future<bool> askToPickDay(
  BuildContext context, {
  required CalendarDay day,
  required String line,
}) async {
  final strings = AppLocalizations.of(context);
  final reading = day.toDateTime();
  final set = await showAppSheet<bool>(
    context: context,
    title: strings.pollPickTitle(reading, reading),
    builder: (_) => _PickBody(line: line),
  );
  return set ?? false;
}

class _PickBody extends StatelessWidget {
  const _PickBody({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Text(
          line,
          style: AppTextStyles.callout.copyWith(
            color: context.colors.textMuted,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: strings.pollPickConfirm,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.pollPickNotYet,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: () => navigator.pop(false),
            ),
          ],
        ),
      ],
    );
  }
}
