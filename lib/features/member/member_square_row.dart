import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// "Between you two" when nothing is owed either way (MvpMemberNoPay): the
/// mint tick on a `mint-tint` circle as wide as a row avatar, then "All
/// square" in `body-strong` over "Nothing owed either way." in `footnote`
/// and `text-muted`, `space-2` by `space-4` padding, at least `row-min`
/// tall. It opens nothing. Screen readers hear its two lines as one.
class MemberSquareRow extends StatelessWidget {
  const MemberSquareRow({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              ExcludeSemantics(
                child: SizedBox.fromSize(
                  size: const Size.square(AppSizes.avatarSm),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.mintTint,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: AppIcon(
                        AppIcons.check,
                        size: AppSizes.iconSm,
                        color: c.mintInk,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WidestWordFits(
                      child: Text(
                        strings.memberMoneySquareTitle,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                    ),
                    WidestWordFits(
                      child: Text(
                        strings.memberMoneySquareMessage,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
