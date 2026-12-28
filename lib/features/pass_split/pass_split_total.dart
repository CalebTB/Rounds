import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../app_icon/app_icon_art.dart';
import '../app_icon/app_icon_choice.dart';
import '../money/money_words.dart';
import '../plus/pass/group_pass.dart';

/// What is being split, at the top of the split screen (V2PlusSplit): a
/// hero card with Rounds' app icon, "Rounds+ for The Usuals" over "Yearly ·
/// what Apple charged", and the amount in `title-2` at the end. It is what
/// Apple charged, so it can't be typed.
///
/// At the largest text the icon goes and the amount sits under the words
/// (V2PlusSplitLarge).
class PassSplitTotal extends StatelessWidget {
  const PassSplitTotal({
    super.key,
    required this.groupName,
    required this.plan,
    required this.amountCents,
  });

  final String groupName;
  final PassPlan plan;
  final int amountCents;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final marked =
        MediaQuery.textScalerOf(context).scale(1) <
        PassSplitAmounts.noMarkFromTextScale;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text(
            strings.passSplitFor(groupName),
            style: AppTextStyles.bodyStrong.copyWith(color: c.text),
          ),
        ),
        Text(
          strings.passSplitPlan(plan.name),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ],
    );
    return AppCard(
      kind: AppCardKind.hero,
      child: MergeSemantics(
        child: TextAndEnd(
          text: marked
              ? Row(
                  spacing: AppSpacing.space3,
                  children: [
                    const AppIconArt(
                      AppIconChoice.standard,
                      size: PassSplitAmounts.mark,
                    ),
                    Expanded(child: words),
                  ],
                )
              : words,
          end: Text(
            strings.amountWithCents(amountCents),
            style: AppTextStyles.title2.copyWith(color: c.text),
          ),
          underGap: 0,
        ),
      ),
    );
  }
}
