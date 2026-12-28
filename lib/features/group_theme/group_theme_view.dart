import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'group_theme_row.dart';

/// The picker (V2ThemePick, V2ThemePicked): "Theme" in `title-1` over the
/// line saying whose look it is, in `callout` and `text-muted`; the app's
/// own look and the four themes, `space-2` apart; and `space-3` under them
/// what happens when Rounds+ ends, in `footnote`.
class GroupThemeView extends StatelessWidget {
  const GroupThemeView({
    super.key,
    required this.groupName,
    required this.picked,
    required this.onPick,
  });

  final String groupName;

  /// The theme on now.
  final GroupTheme picked;
  final void Function(GroupTheme theme) onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space2,
                  AppSpacing.space1,
                  AppSpacing.space1,
                ),
                child: Semantics(
                  header: true,
                  child: WidestWordFits(
                    child: Text(
                      strings.groupThemeTitle,
                      style: AppTextStyles.title1.copyWith(color: c.text),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  0,
                  AppSpacing.space1,
                  AppSpacing.space4,
                ),
                child: Text(
                  strings.groupThemeIntro(groupName),
                  style: AppTextStyles.callout.copyWith(color: c.textMuted),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.space2,
                children: [
                  for (final theme in GroupTheme.values)
                    GroupThemeRow(
                      key: ValueKey(theme),
                      theme: theme,
                      picked: theme == picked,
                      onTap: () => onPick(theme),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space3,
                  AppSpacing.space1,
                  0,
                ),
                child: Text(
                  strings.groupThemeFoot,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
