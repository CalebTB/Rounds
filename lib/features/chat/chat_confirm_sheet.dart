import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a chat message is deleted or reported (MvpChatDelete,
/// MvpChatReport): the [title] in the header, "Delete this message?"; the
/// [message] in `callout` and `text-muted`; then, `space-4` under it, the
/// [confirmLabel] in [tone] over a ghost Cancel, `space-2` apart. Delete's
/// button is `danger`, for what can't be undone; Report's is the primary
/// plum, as the boards draw them. Like every sheet it has the close button
/// too, which the boards leave off.
///
/// Completes with true for [confirmLabel]; false for Cancel or any other
/// way out of the sheet.
Future<bool> askToConfirmChatAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required AppButtonTone tone,
}) async {
  final confirmed = await showAppSheet<bool>(
    context: context,
    title: title,
    builder: (_) =>
        _ConfirmBody(message: message, confirmLabel: confirmLabel, tone: tone),
  );
  return confirmed ?? false;
}

class _ConfirmBody extends StatelessWidget {
  const _ConfirmBody({
    required this.message,
    required this.confirmLabel,
    required this.tone,
  });

  final String message;
  final String confirmLabel;
  final AppButtonTone tone;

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
              tone: tone,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.chatSheetCancel,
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
