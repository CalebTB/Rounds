import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../split/share_swap.dart';
import 'pass_split_form.dart';

/// "Who's in · 7" over the people, in `overline` capitals and `text-muted`,
/// with the small button that shows everyone's amount to type, or makes
/// them even again (V2PlusSplit, V2PlusSplitUneven). With nobody but the
/// buyer in there is nothing to change, and no button (V2PlusSplitOne).
///
/// A new count swaps as the shares do (Motion 70). At the largest text the
/// button goes under the heading (V2PlusSplitLarge).
class PassSplitHeading extends StatelessWidget {
  const PassSplitHeading({super.key, required this.form});

  final PassSplitForm form;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final heading = strings.passSplitWhosIn(form.count);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space3,
        AppSpacing.space1,
        AppSpacing.space1,
      ),
      // As tall as the button's tap area, with a button or without, so the
      // people under it stay put.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.space2,
          runSpacing: AppSpacing.space1,
          children: [
            Semantics(
              header: true,
              label: heading,
              child: ShareSwap(
                text: heading.toUpperCase(),
                style: AppTextStyles.overline.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ),
            if (form.someoneElseIn)
              AppButton(
                label: form.listed
                    ? strings.passSplitMakeEven
                    : strings.passSplitChangeShares,
                size: AppButtonSize.small,
                tone: AppButtonTone.secondary,
                onPressed: form.listed ? form.makeEven : form.changeShares,
              ),
          ],
        ),
      ),
    );
  }
}
