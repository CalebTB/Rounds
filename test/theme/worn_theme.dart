import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

/// [base] as a group's theme would change it: another `plum`, `coral` and
/// `lavender`, and other inks. The stand-ins are tokens too, picked only
/// to differ from what they replace. The real themes are themes-1 Part B.
AppColors wornTheme(AppColors base) => base.copyWith(
  plum: base.ocean,
  coral: base.sunny,
  lavender: base.sky,
  text: base.pine,
  onCoral: base.onBerry,
);

/// [child] under [base] worn as [wornTheme] changes it, keeping the rest
/// of the theme around it.
Widget wearing(AppColors base, {required Widget child}) => Builder(
  builder: (context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        extensions: [
          for (final e in theme.extensions.values)
            if (e is! AppColors) e,
          wornTheme(base),
        ],
      ),
      child: child,
    );
  },
);
