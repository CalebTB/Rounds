import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../app_icon/app_icon_providers.dart';
import '../../events/events_providers.dart';
import '../../group_theme/group_theme_providers.dart';

/// Closes the thank-you and opens a page on the tab under it, given that
/// tab's root.
typedef ThanksGo = void Function(String Function(String tabRoot) page);

/// "Good first things" on the thank-you (V2PlusThanks): only those that
/// lead somewhere (Decided 19). The photos of the group's last event, once
/// it has had one; its theme, for its owner, who alone can pick one; and
/// the app icons, on an iPhone. With none of them there is no heading
/// either.
class ThanksFirstThings extends ConsumerWidget {
  const ThanksFirstThings({
    super.key,
    required this.groupId,
    required this.onGo,
  });

  final String groupId;
  final ThanksGo onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final last = ref
        .watch(pastEventsProvider(groupId))
        .value
        ?.where((past) => !past.event.isCancelled)
        .firstOrNull
        ?.event;
    final rows = [
      if (last != null)
        AppListRow(
          kind: AppListRowKind.setting,
          leading: const AppRowIcon(AppIcons.photo),
          title: strings.plusBuyFirstPhotos,
          subtitle: strings.plusBuyFirstPhotosDetail(last.title),
          onTap: () => onGo((tab) => AppRoutes.eventPhotosOn(tab, last.id)),
        ),
      if (ref.watch(groupThemeCanPickProvider(groupId)) ?? false)
        AppListRow(
          kind: AppListRowKind.setting,
          leading: const AppRowIcon(AppIcons.theme),
          title: strings.plusBuyFirstTheme,
          subtitle: strings.plusBuyFirstThemeDetail,
          onTap: () => onGo(
            (tab) => AppRoutes.groupThemeOver(
              AppRoutes.youGroupManageOn(tab, groupId),
            ),
          ),
        ),
      if (ref.watch(appIconOfferedProvider).value ?? false)
        AppListRow(
          kind: AppListRowKind.setting,
          leading: const AppRowIcon(AppIcons.twinkle),
          title: strings.plusBuyFirstIcon,
          subtitle: strings.plusBuyFirstIconDetail,
          onTap: () => onGo(AppRoutes.appIconOn),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space3),
      child: AppListGroup(label: strings.plusBuyFirst, children: rows),
    );
  }
}
