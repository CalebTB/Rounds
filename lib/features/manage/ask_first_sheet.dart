import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a member is removed (MvpManageRemove) or the group is left
/// (MvpManageLeave): [title] naming who or what ("Remove Tess?", "Leave
/// The Usuals?"), [message] in a `callout` line in `text-muted`, then
/// `space-4` under it the `danger` [confirmLabel] over a ghost Cancel,
/// `space-2` apart (Sheet README, a confirm for something that can't be
/// undone). Like every sheet it has the close button too, which the boards
/// leave off (Sprint 0's sheets).
///
/// The words are the boards' own: the chats came back in Sprint 9, and
/// what is owed, "stays on the books until it's settled", in Sprint 10.
///
/// [notice] goes between the words and the buttons: Leave and Delete
/// group's "Apple keeps charging you" (plus-1 Part D). It keeps its own
/// space to the buttons, so one that shows nothing changes nothing.
///
/// Completes with true for [confirmLabel]; false for Cancel or any other
/// way out of the sheet.
Future<bool> askFirst(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  Widget? notice,
}) async {
  final yes = await showAppSheet<bool>(
    context: context,
    title: title,
    builder: (_) =>
        _AskBody(message: message, confirmLabel: confirmLabel, notice: notice),
  );
  return yes ?? false;
}

class _AskBody extends StatelessWidget {
  const _AskBody({
    required this.message,
    required this.confirmLabel,
    required this.notice,
  });

  final String message;
  final String confirmLabel;
  final Widget? notice;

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
          children: [
            ?notice,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space2,
              children: [
                AppButton(
                  label: confirmLabel,
                  tone: AppButtonTone.danger,
                  onPressed: () => navigator.pop(true),
                ),
                AppButton(
                  label: strings.topBarCancel,
                  size: AppButtonSize.medium,
                  tone: AppButtonTone.ghost,
                  onPressed: () => navigator.pop(false),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
