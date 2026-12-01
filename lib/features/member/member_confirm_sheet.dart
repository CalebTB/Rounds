import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a member is blocked or reported, in the Block sheet's shape
/// (MvpMemberBlock; Report's has no board, Caleb, Dec 1): the [title] in
/// the header, "Block Alex?"; the [message] in `callout` and
/// `text-muted`; then, `space-4` under it, the primary [confirmLabel] over
/// a ghost Cancel, `space-2` apart. Like every sheet it has the close
/// button too, which the board leaves off.
///
/// Completes with true for [confirmLabel]; false for Cancel or any other
/// way out of the sheet.
Future<bool> askToConfirmMemberAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final confirmed = await showAppSheet<bool>(
    context: context,
    title: title,
    builder: (_) => _ConfirmBody(message: message, confirmLabel: confirmLabel),
  );
  return confirmed ?? false;
}

class _ConfirmBody extends StatelessWidget {
  const _ConfirmBody({required this.message, required this.confirmLabel});

  final String message;
  final String confirmLabel;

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
          message,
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
              label: confirmLabel,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.memberCancel,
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
