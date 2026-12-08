import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a circle is deleted, from Edit circle's Delete circle row:
/// "Delete this circle?", that its events stay, seen only by the people in
/// it, in `callout` and `text-muted`, then, `space-4` under it, a `danger`
/// Delete over a ghost Keep it, `space-2` apart, as Change an expense's
/// delete sheet draws them. No board draws it.
///
/// Completes with true for Delete; false for Keep it or any other way out
/// of the sheet, which leaves the circle as it is.
Future<bool> askToDeleteCircle(BuildContext context) async {
  final strings = AppLocalizations.of(context);
  final delete = await showAppSheet<bool>(
    context: context,
    title: strings.circleDeleteTitle,
    builder: (_) => const _DeleteBody(),
  );
  return delete ?? false;
}

class _DeleteBody extends StatelessWidget {
  const _DeleteBody();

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
          strings.circleDeleteNote,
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
              label: strings.circleDeleteConfirm,
              tone: AppButtonTone.danger,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.circleDeleteKeep,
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
