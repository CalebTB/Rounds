import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a new code is made (MvpCrewInviteNew): "Make a new code?",
/// what it means in a `callout` line in `text-muted`, then `space-4` under
/// it the plum Make a new code over a ghost Cancel, `space-2` apart. Like
/// every sheet it has the close button too. The board says "link", and the
/// QR and the link go with it; until Sprint 13 there is only the code.
///
/// Completes with true for Make a new code; false for Cancel or any other
/// way out of the sheet.
Future<bool> askToMakeNewCode(BuildContext context) async {
  final strings = AppLocalizations.of(context);
  final make = await showAppSheet<bool>(
    context: context,
    title: strings.inviteNewCodeTitle,
    builder: (_) => const _NewCodeBody(),
  );
  return make ?? false;
}

class _NewCodeBody extends StatelessWidget {
  const _NewCodeBody();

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
          strings.inviteNewCodeMessage,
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
              label: strings.inviteNewCodeConfirm,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.inviteNewCodeCancel,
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
