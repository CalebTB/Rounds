import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/group_limits_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/tab_of_page.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../app_icon/app_icon_choice.dart';
import '../../app_icon/app_icon_providers.dart';
import '../../events/events_providers.dart';
import '../../group_theme/group_theme_providers.dart';
import '../../group_theme/group_theme_route.dart';
import '../../group_theme/group_theme_words.dart';
import '../../photos/album/album_route.dart';
import '../../photos/album/album_words.dart';
import '../../photos/data/photo_reads.dart';

/// "What The Usuals has", on the pass page (V2PlusPass): what Rounds+
/// gives the group, each line with its icon. Album, Theme and App icon
/// open something, so each is there only where it leads somewhere (Decided
/// 19): Album once a photo is in it or an event is over to add some from,
/// Theme for the owner, who alone can pick one, and App icon on a phone
/// that can swap its icon. The rest only say it. More room's numbers are
/// the group's own limits.
class PassHas extends ConsumerWidget {
  const PassHas({super.key, required this.groupId, required this.groupName});

  final String groupId;
  final String groupName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final album = ref.watch(photoAlbumProvider(groupId)).value;
    final past = ref.watch(pastEventsProvider(groupId)).value;
    // Only once both have said so: a line that is there stays put.
    final noAlbum =
        (album?.events.isEmpty ?? false) &&
        (past?.every((summary) => summary.event.isCancelled) ?? false);
    final picksTheme = ref.watch(groupThemeCanPickProvider(groupId)) ?? false;
    final limits = ref.watch(groupLimitsProvider(groupId)).value;
    final swapsIcon = ref.watch(appIconOfferedProvider).value ?? false;
    return AppListGroup(
      label: strings.plusPassHas(groupName),
      children: [
        if (!noAlbum)
          AppListRow(
            leading: const AppRowIcon(AppIcons.photo),
            title: strings.photosAlbumTitle,
            subtitle: album == null ? null : strings.albumCounts(album),
            kind: AppListRowKind.setting,
            onTap: () => unawaited(
              openAlbum(context, groupId, from: AlbumFrom.settings),
            ),
          ),
        if (picksTheme) _ThemeLine(groupId: groupId),
        AppListRow(
          leading: const AppRowIcon(AppIcons.chatSquare),
          title: strings.plusPassChats,
          subtitle: strings.plusPassChatsDetail,
          kind: AppListRowKind.setting,
        ),
        AppListRow(
          leading: const AppRowIcon(AppIcons.search),
          title: strings.plusPassSearch,
          subtitle: strings.plusPassSearchDetail,
          kind: AppListRowKind.setting,
        ),
        AppListRow(
          leading: const AppRowIcon(AppIcons.moreRoom),
          title: strings.plusPassRoom,
          subtitle: limits == null || !limits.hasPlus
              ? null
              : strings.plusPassRoomDetail(
                  limits.wishLinksMaxCount,
                  limits.pollChoicesMaxCount,
                  limits.pollMaxDays,
                ),
          kind: AppListRowKind.setting,
        ),
        if (swapsIcon) const _AppIconLine(),
      ],
    );
  }
}

/// Theme, with the one the group wears. It opens the picker over the pass
/// page.
class _ThemeLine extends ConsumerWidget {
  const _ThemeLine({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AppListRow(
      leading: const AppRowIcon(AppIcons.theme),
      title: strings.groupThemeTitle,
      subtitle: ref.watch(groupThemePickProvider(groupId))?.label(strings),
      kind: AppListRowKind.setting,
      onTap: () => unawaited(openGroupTheme(context)),
    );
  }
}

/// App icon, with the one this phone wears now. It opens the picker, in
/// the tab the pass page is in.
class _AppIconLine extends ConsumerWidget {
  const _AppIconLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final picked =
        ref.watch(appIconPickedProvider).value ?? AppIconChoice.standard;
    return AppListRow(
      leading: const AppRowIcon(AppIcons.twinkle),
      title: strings.settingsAppIcon,
      subtitle: strings.plusPassIconYours(picked.label(strings)),
      kind: AppListRowKind.setting,
      onTap: () =>
          unawaited(context.push(AppRoutes.appIconOn(tabOfPage(context).path))),
    );
  }
}
