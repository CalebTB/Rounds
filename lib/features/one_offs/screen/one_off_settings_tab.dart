import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../groups/my_groups.dart';
import '../../money/money_providers.dart';
import '../../you/you_providers.dart';
import '../../your_groups/group_names.dart';
import 'one_off_settings_this.dart';
import 'one_off_top_bar.dart';
import 'profile_line.dart';

/// A one-off's Settings tab (V2OneOffSettings, Sprint 17): "Settings" in
/// `large-title`, then This one-off, the one-off itself, Mute this one-off
/// and Leave this one-off (`OneOffSettingsThis`), then You: Profile and
/// pay links ("Caleb · Venmo, Cash App"), Your groups and Notifications
/// and account, which open Your profile, Your groups and Settings inside
/// this tab.
class OneOffSettingsTab extends ConsumerWidget {
  const OneOffSettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final eventId = ref.watch(currentOneOffIdProvider);
    final groups = ref.watch(myGroupsProvider).value ?? const [];
    final me = ref.watch(currentPersonProvider)?.id;
    final profileLine = oneOffProfileLine(
      strings,
      firstName: ref.watch(youProfileProvider).value?.firstName,
      links: me == null ? null : ref.watch(payLinksProvider(me)).value,
    );
    const tab = AppRoutes.oneOffSettings;
    return AppScreen(
      topBar: const OneOffTopBar(),
      body: ListView(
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
                    AppSpacing.space4,
                  ),
                  child: Semantics(
                    header: true,
                    child: OneWordFits(
                      strings.oneOffSettingsTitle,
                      style: AppTextStyles.largeTitle.copyWith(color: c.text),
                    ),
                  ),
                ),
                if (eventId != null)
                  OneOffSettingsThis(key: ValueKey(eventId), eventId: eventId),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space5),
                  child: AppListGroup(
                    label: strings.oneOffSettingsYou,
                    children: [
                      AppListRow(
                        leading: const AppRowIcon(AppIcons.person),
                        title: strings.oneOffSettingsProfile,
                        subtitle: profileLine,
                        onTap: () => context.go(AppRoutes.youOn(tab)),
                      ),
                      AppListRow(
                        leading: const AppRowIcon(AppIcons.tabCrew),
                        title: strings.oneOffSettingsGroups,
                        subtitle: groups.isEmpty
                            ? null
                            : groupNamesLine(strings, [
                                for (final group in groups) group.name,
                              ]),
                        onTap: () => context.go(AppRoutes.youGroupsOn(tab)),
                      ),
                      AppListRow(
                        leading: const AppRowIcon(AppIcons.bell),
                        title: strings.oneOffSettingsAccount,
                        subtitle: strings.oneOffSettingsAccountDetail,
                        onTap: () => context.go(AppRoutes.settingsOn(tab)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
