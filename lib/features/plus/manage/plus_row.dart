import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../app_icon/app_icon_art.dart';
import '../../app_icon/app_icon_choice.dart';

/// The Rounds+ row's look, in a group of its own (V2PlusManageFree,
/// V2PlusManageOn): the Rounds mark on its plum tile at `avatar-md`,
/// "Rounds+" in `body-strong`, and a chevron. While the group has it,
/// [chip] follows the word `space-2` on, going under it once they don't
/// fit side by side, and [line] is under both.
class PlusRow extends StatelessWidget {
  const PlusRow({super.key, required this.onTap, this.chip, this.line});

  final VoidCallback onTap;
  final Widget? chip;
  final Widget? line;

  @override
  Widget build(BuildContext context) {
    final name = WidestWordFits(
      child: Text(
        AppLocalizations.of(context).plusPassRow,
        style: AppTextStyles.bodyStrong.copyWith(color: context.colors.text),
      ),
    );
    final beside = chip;
    return AppListGroup(
      children: [
        Pressable(
          onTap: onTap,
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
                  const AppIconArt(
                    AppIconChoice.standard,
                    size: AppSizes.avatarMd,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (beside == null)
                          name
                        else
                          TextAndEnd(
                            text: name,
                            end: beside,
                            beside: AppSpacing.space2,
                            endMaxShare: null,
                            follows: true,
                          ),
                        ?line,
                      ],
                    ),
                  ),
                  const AppRowChevron(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The words of [PlusRow.line], in `footnote` and `text-muted`.
class PlusRowLine extends StatelessWidget {
  const PlusRowLine(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => WidestWordFits(
    child: Text(
      words,
      style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
    ),
  );
}
