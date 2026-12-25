import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

/// The four themes a group can wear (themes-1), without the app's own
/// look.
final groupThemes = [
  for (final theme in GroupTheme.values)
    if (theme != GroupTheme.original) theme,
];

/// [base], the app's own light or dark colours, as a group wearing [theme]
/// shows them: the same side of the theme.
AppColors wornTheme(AppColors base, [GroupTheme theme = GroupTheme.ocean]) {
  assert(base == AppColors.light || base == AppColors.dark);
  return GroupThemeColors.of(
    theme,
    base == AppColors.light ? Brightness.light : Brightness.dark,
  );
}

/// [child] under [base] worn as [wornTheme] changes it, keeping the rest
/// of the theme around it.
Widget wearing(
  AppColors base, {
  GroupTheme theme = GroupTheme.ocean,
  required Widget child,
}) => Builder(
  builder: (context) {
    final around = Theme.of(context);
    return Theme(
      data: around.copyWith(
        extensions: [
          for (final e in around.extensions.values)
            if (e is! AppColors) e,
          wornTheme(base, theme),
        ],
      ),
      child: child,
    );
  },
);
