import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before an event is cancelled (MvpEditCancel), from the host's More
/// menu and from Edit event's Cancel event row alike (Sprint 5, decision
/// 9): "Cancel Friendsgiving?", naming the event [title], what it means in
/// a `callout` line in `text-muted`, then `space-4` under it a `danger`
/// Cancel event over a ghost Keep event, `space-2` apart (Sheet README, a
/// confirm for something that can't be undone). Like every sheet it has
/// the close button too, which the board leaves off.
///
/// The line says "Everyone who was invited will be told. This can't be
/// undone.": pushes tell them (Sprint 6). The board's middle sentence, the
/// chat and the bring list going with it, waits for those parts to exist
/// (Sprints 9 and 12; Sprint 5, decision 5).
///
/// Completes with true for Cancel event; false for Keep event or any
/// other way out of the sheet.
Future<bool> askToCancelEvent(
  BuildContext context, {
  required String title,
}) async {
  final strings = AppLocalizations.of(context);
  final cancel = await showAppSheet<bool>(
    context: context,
    title: strings.eventCancelTitle(title),
    builder: (_) => const _CancelBody(),
  );
  return cancel ?? false;
}

class _CancelBody extends StatelessWidget {
  const _CancelBody();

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
          strings.eventCancelBody,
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
              label: strings.eventCancelConfirm,
              tone: AppButtonTone.danger,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.eventCancelKeep,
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
