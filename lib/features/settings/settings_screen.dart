import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'pushes_off_banner.dart';
import 'settings_app_icon_row.dart';
import 'settings_appearance_section.dart';
import 'settings_account_actions.dart';
import 'settings_more_rows.dart';
import 'settings_prefs_section.dart';
import 'settings_try_theme.dart';

/// Settings (MvpSettings, MvpSettingsEnd, MvpSettingsOff), pushed over
/// Your profile inside the tab it was opened from, keeping the tab bar,
/// with back to Profile.
///
/// Under "Settings" in `title-1`: the pushes-off banner while the phone
/// has them off; the notification choices, which save as they change;
/// Appearance (Automatic, Light or Dark; kept on the phone); on iPhone,
/// App icon (V2SettingsAppIcon, plus-2); then Calendar feed, Help and Terms, Sign out, Delete account and the
/// line saying who is signed in. It scrolls as one.
///
/// Offline, the one-line offline banner says the choices wait for the
/// connection, and they can't be changed (`OfflineStrip`); the rest still
/// works, Sign out included.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final groupId = ref.watch(currentGroupIdProvider);
    // Kept in hand for Delete account, which asks whether you own it.
    if (groupId != null) ref.watch(crewGroupProvider(groupId));
    final tabRoot = _tabRoot(context);
    final actions = SettingsAccountActions(context, ref);
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.settingsBack,
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.youOn(tabRoot)),
      ),
      body: Semantics(
        namesRoute: true,
        label: strings.settingsTitle,
        child: OfflineStrip(
          offline: !online,
          waiting: strings.settingsOfflineDetail,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: ContentMargins(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.space6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Title(),
                        const PushesOffBanner(),
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.space3,
                          ),
                          child: SettingsPrefsSection(enabled: online),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: AppSpacing.space5),
                          child: SettingsAppearanceSection(),
                        ),
                        const SettingsTryTheme(),
                        SettingsAppIconRow(
                          onOpen: () =>
                              context.push(AppRoutes.appIconOn(tabRoot)),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.space5,
                          ),
                          child: SettingsMoreRows(
                            onCalendarFeed: () =>
                                context.push(AppRoutes.calendarFeedOn(tabRoot)),
                            onSignOut: actions.signOut,
                            onDelete: actions.deleteAccount,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The tab Settings was opened in: its path, less Your profile and
  /// Settings.
  static String _tabRoot(BuildContext context) {
    final path = GoRouterState.of(context).matchedLocation;
    const tail = '/${AppRoutes.youSegment}/${AppRoutes.settingsSegment}';
    final at = path.lastIndexOf(tail);
    return at <= 0 ? AppRoutes.home : path.substring(0, at);
  }
}

/// "Settings" in `title-1`, `space-2` above and below and `space-1` in
/// from the sides. At the largest text on a small phone the one word
/// shrinks to fit rather than break (`OneWordFits`).
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space1,
        vertical: AppSpacing.space2,
      ),
      child: Semantics(
        header: true,
        child: OneWordFits(
          AppLocalizations.of(context).settingsTitle,
          style: AppTextStyles.title1.copyWith(color: context.colors.text),
        ),
      ),
    );
  }
}
