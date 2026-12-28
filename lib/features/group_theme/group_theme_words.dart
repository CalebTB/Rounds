import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';

/// What a theme is called, and the line under its name in the picker
/// (V2ThemePick).
extension GroupThemeWords on GroupTheme {
  String label(AppLocalizations strings) => switch (this) {
    GroupTheme.original => strings.groupThemeOriginal,
    GroupTheme.ocean => strings.groupThemeOcean,
    GroupTheme.forest => strings.groupThemeForest,
    GroupTheme.sunset => strings.groupThemeSunset,
    GroupTheme.mono => strings.groupThemeMono,
  };

  String detail(AppLocalizations strings) => switch (this) {
    GroupTheme.original => strings.groupThemeOriginalDetail,
    GroupTheme.ocean => strings.groupThemeOceanDetail,
    GroupTheme.forest => strings.groupThemeForestDetail,
    GroupTheme.sunset => strings.groupThemeSunsetDetail,
    GroupTheme.mono => strings.groupThemeMonoDetail,
  };
}
