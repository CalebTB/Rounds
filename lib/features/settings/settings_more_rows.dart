import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/app_config.dart';
import '../../core/links/link_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../whats_new/whats_new_card.dart';
import '../tour/tour_providers.dart';
import '../tour/tour_runner.dart';
import '../whats_new/whats_new_providers.dart';
import 'settings_action_row.dart';
import 'settings_providers.dart';

/// Settings under the reminder times (MvpSettings, MvpSettingsEnd), each
/// group `space-5` under the one before: Calendar feed; What's new, while
/// the app has cards for its version (V2SettingsWhatsNew, whats-new-1),
/// Take the tour, outside a one-off (V2SettingsTour, tour-1), then Help
/// and contact, Privacy policy and Terms, each hidden until the
/// app config has its value (Sprint 11, decisions 1 and 8; Sprint 17.6,
/// which split the privacy policy from the terms); Sign out and the red
/// Delete account;
/// then, `space-4` down, "Rounds 1.0 · signed in as …" in `caption` and
/// `text-subtle`, centred.
class SettingsMoreRows extends ConsumerWidget {
  const SettingsMoreRows({
    super.key,
    required this.onCalendarFeed,
    required this.onSignOut,
    required this.onDelete,
  });

  final VoidCallback onCalendarFeed;
  final VoidCallback onSignOut;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final links = ref.watch(settingsLinksProvider);
    final privacy = links.privacyPage;
    final terms = links.termsPage;
    final email = ref.watch(currentPersonProvider)?.email;
    final whatsNew = ref.watch(whatsNewReleaseProvider);
    final inOneOff = ref.watch(currentOneOffIdProvider) != null;
    final help = [
      if (whatsNew != null)
        AppListRow(
          leading: const ExcludeSemantics(child: AppRowIcon(AppIcons.sparkle)),
          title: strings.settingsWhatsNew,
          subtitle: strings.settingsWhatsNewDetail(
            AppConfig.appName,
            whatsNew.shownVersion,
          ),
          kind: AppListRowKind.setting,
          onTap: () => _openWhatsNew(context, ref, whatsNew),
        ),
      if (!inOneOff)
        AppListRow(
          leading: const ExcludeSemantics(child: AppRowIcon(AppIcons.compass)),
          title: strings.settingsTour,
          subtitle: strings.settingsTourDetail(AppConfig.appName),
          kind: AppListRowKind.setting,
          onTap: () => unawaited(_takeTheTour(context, ref)),
        ),
      if (links.helpEmail.isNotEmpty)
        AppListRow(
          leading: const ExcludeSemantics(child: AppRowIcon(AppIcons.help)),
          title: strings.settingsHelp,
          subtitle: strings.settingsHelpDetail(AppConfig.appName),
          kind: AppListRowKind.setting,
          onTap: () => _open(
            context,
            () => ref.read(helpMailProvider).write(links.helpEmail),
          ),
        ),
      if (privacy != null)
        AppListRow(
          leading: const ExcludeSemantics(child: AppRowIcon(AppIcons.document)),
          title: strings.settingsPrivacy,
          kind: AppListRowKind.setting,
          onTap: () =>
              _open(context, () => ref.read(linkOpenerProvider).open(privacy)),
        ),
      if (terms != null)
        AppListRow(
          leading: const ExcludeSemantics(child: AppRowIcon(AppIcons.document)),
          title: strings.settingsTerms,
          kind: AppListRowKind.setting,
          onTap: () =>
              _open(context, () => ref.read(linkOpenerProvider).open(terms)),
        ),
    ];
    final groups = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space5,
      children: [
        AppListGroup(
          children: [
            AppListRow(
              leading: const ExcludeSemantics(
                child: AppRowIcon(AppIcons.calendar),
              ),
              title: strings.settingsCalendarFeed,
              subtitle: strings.settingsCalendarFeedDetail,
              kind: AppListRowKind.setting,
              onTap: onCalendarFeed,
            ),
          ],
        ),
        if (help.isNotEmpty) AppListGroup(children: help),
        AppListGroup(
          children: [
            SettingsActionRow(
              icon: AppIcons.leave,
              title: strings.settingsSignOut,
              onTap: onSignOut,
            ),
            SettingsActionRow(
              icon: AppIcons.trash,
              title: strings.settingsDeleteAccount,
              danger: true,
              onTap: onDelete,
            ),
          ],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        groups,
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          // A long address shrinks the line rather than break inside it.
          child: Center(
            child: WidestWordFits(
              child: Text(
                email == null || email.isEmpty
                    ? strings.settingsFooter(
                        AppConfig.appName,
                        AppConfig.versionName,
                      )
                    : strings.settingsFooterSignedIn(
                        AppConfig.appName,
                        AppConfig.versionName,
                        email,
                      ),
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(color: c.textSubtle),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Opens the What's new deck from its first window, over Settings, and
  /// records it as seen, so the next plain open doesn't show it again
  /// (whats-new-1, Builds 4 and 11).
  static void _openWhatsNew(
    BuildContext context,
    WidgetRef ref,
    WhatsNewRelease release,
  ) {
    ref.read(whatsNewSeenProvider).mark(release.version);
    unawaited(
      ref
          .read(whatsNewOpenerProvider)
          .open(context, release, fromSettings: true),
    );
  }

  /// Take the tour (tour-1, Builds 16): marks the offer done, so an owed
  /// one doesn't follow, closes Settings back to the root of its tab with
  /// its usual back move (Home, when it was opened from Home), and once
  /// Settings has gone plays the tour from its first stop, with no offer,
  /// for the selected group. The tour switches to each stop's tab itself.
  /// It plays over the tab's own navigator, which outlives Settings.
  static Future<void> _takeTheTour(BuildContext context, WidgetRef ref) async {
    final personId = ref.read(currentPersonProvider)?.id;
    final runner = ref.read(tourRunnerProvider);
    if (personId != null) {
      await ref.read(tourMemoryProvider).markDone(personId);
      if (!context.mounted) return;
    }
    final settings = ModalRoute.of(context);
    final tab = Navigator.of(context).context;
    final tabRoot = _tabRootOf(GoRouterState.of(context).matchedLocation);
    context.go(tabRoot);
    await settings?.completed;
    if (!tab.mounted) return;
    await runner.start(tab, from: TourStart.settings);
  }

  /// The root of the tab Settings at [location] is in, as Settings reads
  /// it: the path less Your profile and Settings.
  static String _tabRootOf(String location) {
    const tail = '/${AppRoutes.youSegment}/${AppRoutes.settingsSegment}';
    final at = location.lastIndexOf(tail);
    return at <= 0 ? AppRoutes.home : location.substring(0, at);
  }

  /// Opens the phone's mail app or browser with [open]; when it can't, a
  /// problem toast says so, and its Retry tries again.
  static void _open(BuildContext context, Future<bool> Function() open) {
    final toasts = ToastHost.of(context);
    final failed = AppLocalizations.of(context).settingsOpenFailed;
    Future<void> run() async {
      if (!await open()) {
        toasts.show(AppToastMessage.problem(failed, onRetry: run));
      }
    }

    unawaited(run());
  }
}
