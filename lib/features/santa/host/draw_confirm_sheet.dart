import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Asks before names are drawn (MvpSantaDraw): "Draw names for 7
/// people?", what drawing means in a `callout` line in `text-muted`, then
/// Draw names over a ghost Not yet, `space-2` apart. Like every sheet it
/// has the close button too.
///
/// Completes with true for Draw names; false for Not yet or any other way
/// out of the sheet.
Future<bool> askToDraw(BuildContext context, {required int people}) async {
  final strings = AppLocalizations.of(context);
  final draw = await showAppSheet<bool>(
    context: context,
    title: strings.santaHostDrawTitle(people),
    builder: (_) => const _DrawBody(),
  );
  return draw ?? false;
}

class _DrawBody extends StatelessWidget {
  const _DrawBody();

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
          strings.santaHostDrawBody,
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
              label: strings.santaHostDrawNames,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.santaHostDrawNotYet,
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
