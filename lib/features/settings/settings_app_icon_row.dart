import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../app_icon/app_icon_art.dart';
import '../app_icon/app_icon_choice.dart';
import '../app_icon/app_icon_providers.dart';

/// Settings' App icon row (V2SettingsAppIcon; plus-2 Part B), in a group
/// of its own `space-5` under Appearance: the icon the phone wears now,
/// "App icon" over its name, and a chevron to the picker.
///
/// Only on a phone that can swap its icon, so an iPhone, and only once one
/// of the person's groups has Rounds+ (`appIconShownProvider`). Otherwise
/// it takes no room and nothing says it is missing (hidden-1). It comes
/// and goes by itself as Rounds+ starts and ends.
class SettingsAppIconRow extends ConsumerWidget {
  const SettingsAppIconRow({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) => WhileShown(
    listen: liveAppIconShownProvider,
    child: ref.watch(appIconShownProvider)
        ? _row(context, ref)
        : const SizedBox.shrink(),
  );

  Widget _row(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final picked =
        ref.watch(appIconPickedProvider).value ?? AppIconChoice.standard;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space5),
      child: AppListGroup(
        children: [
          AppListRow(
            leading: AppIconArt(picked, size: AppSizes.iconButton),
            title: strings.settingsAppIcon,
            subtitle: picked.label(strings),
            kind: AppListRowKind.setting,
            onTap: onOpen,
          ),
        ],
      ),
    );
  }
}
