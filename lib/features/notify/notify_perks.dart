import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// What notifications bring, as MvpNotify lists it: four rows in one group
/// on `surface` (`AppListGroup`), each an icon on its `bg` tile, a
/// `body-strong` line and a `footnote` line under it.
///
/// Rounds' own words, not settings: nothing here can be tapped.
class NotifyPerks extends StatelessWidget {
  const NotifyPerks({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppListGroup(
      children: [
        _Perk(
          icon: AppIcons.calendar,
          title: strings.notifyRemindersTitle,
          note: strings.notifyRemindersNote,
        ),
        _Perk(
          icon: AppIcons.checkLight,
          title: strings.notifyAnswersTitle,
          note: strings.notifyAnswersNote,
        ),
        _Perk(
          icon: AppIcons.gift,
          title: strings.notifyBirthdaysTitle,
          note: strings.notifyBirthdaysNote,
        ),
        _Perk(
          icon: AppIcons.money,
          title: strings.notifyPaybacksTitle,
          note: strings.notifyPaybacksNote,
        ),
      ],
    );
  }
}

/// One row: the icon tile, then the two lines, `space-3` apart, at least
/// `row-min` tall. The lines wrap in full rather than end in "…", since
/// they are the app's own few words; once the widest word wouldn't fit
/// beside the tile, the tile goes over them (`TextAndEnd`). The hairline
/// above it starts and stops `space-4` in from the group's edges: the board
/// pads the group by `space-4` on both sides and draws each row's top line
/// inside that padding.
class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.title, required this.note});

  final AppIcons icon;
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return RowHairline(
      hasLeading: false,
      endInset: AppSpacing.space4,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: TextAndEnd(
            endLeads: true,
            endMaxShare: null,
            underGap: AppSpacing.space2,
            end: ExcludeSemantics(child: AppRowIcon(icon)),
            text: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                OneWordFits(
                  title,
                  style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                ),
                OneWordFits(
                  note,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
