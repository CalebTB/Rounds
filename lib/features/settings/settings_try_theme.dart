import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/appearance/group_theme_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Settings' "Try a theme", in development and profile builds only
/// (themes-1; no board): one row under Appearance that shows the selected
/// group in the next look each time it is tapped, the app's own, then
/// Ocean, Forest, Sunset and Mono, with the crossfade.
///
/// It is how a theme is seen before a group can be given one. What is
/// tried stays on this phone until the app closes
/// (`triedGroupThemesProvider`). Nothing shows in a release build, in a
/// test that doesn't offer it, or inside a one-off, which keeps the app's
/// own look.
class SettingsTryTheme extends ConsumerWidget {
  const SettingsTryTheme({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupId = ref.watch(currentGroupIdProvider);
    final inOneOff = ref.watch(currentOneOffIdProvider) != null;
    if (!ref.watch(tryGroupThemeOfferedProvider) ||
        groupId == null ||
        inOneOff) {
      return const SizedBox.shrink();
    }
    final strings = AppLocalizations.of(context);
    final worn = ref.watch(groupThemeProvider(groupId));
    const looks = GroupTheme.values;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space3),
      child: AppListGroup(
        children: [
          AppListRow(
            title: strings.settingsTryTheme,
            subtitle: strings.settingsTryThemeDetail,
            kind: AppListRowKind.setting,
            trailing: AppRowValue(groupThemeName(strings, worn)),
            onTap: () => ref
                .read(triedGroupThemesProvider.notifier)
                .wear(groupId, looks[(worn.index + 1) % looks.length]),
          ),
        ],
      ),
    );
  }
}

/// What [theme] is called.
String groupThemeName(AppLocalizations strings, GroupTheme theme) =>
    switch (theme) {
      GroupTheme.original => strings.groupThemeOriginal,
      GroupTheme.ocean => strings.groupThemeOcean,
      GroupTheme.forest => strings.groupThemeForest,
      GroupTheme.sunset => strings.groupThemeSunset,
      GroupTheme.mono => strings.groupThemeMono,
    };
