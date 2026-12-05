import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/appearance/theme_choice.dart';
import '../../core/appearance/theme_choice_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Settings' Appearance (Caleb, Dec 5; no board): Automatic, Light or Dark
/// on the view switch, under an overline heading laid out as "Remind me
/// before an event" is, with "Automatic matches your phone." under it in
/// `footnote` and `text-muted`.
///
/// The pick shows at once and is kept on the phone, so it works offline
/// and signed out.
class SettingsAppearanceSection extends ConsumerWidget {
  const SettingsAppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Semantics(
            header: true,
            child: Text(
              strings.settingsAppearanceHeading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        AppViewSwitch<ThemeChoice>(
          semanticLabel: strings.settingsAppearanceHeading,
          picked: ref.watch(themeChoiceProvider),
          onPicked: ref.read(themeChoiceProvider.notifier).pick,
          options: [
            AppChoiceOption(
              value: ThemeChoice.automatic,
              label: strings.settingsAppearanceAutomatic,
            ),
            AppChoiceOption(
              value: ThemeChoice.light,
              label: strings.settingsAppearanceLight,
            ),
            AppChoiceOption(
              value: ThemeChoice.dark,
              label: strings.settingsAppearanceDark,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Text(
            strings.settingsAppearanceNote,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }
}
