import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/navigation/tab_of_page.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/group_summary.dart';
import '../groups/my_groups.dart';
import 'your_group_card.dart';

/// Your groups (V2YouGroups), pushed over Your profile inside the tab it
/// was opened from, keeping the tab bar, with back to Profile (Sprint 16).
///
/// "Your groups" in `title-1`, the line saying one profile and one set of
/// pay links cover them all, then one card for each group, oldest joined
/// first, `space-2` apart (`YourGroupCard`), their tiles taking lavender,
/// sunny and mint in turn. Tapping a group selects it and lands on its
/// Group settings in this tab; tapping the selected one opens its Group
/// settings.
///
/// The groups saved on the phone show at once, offline too; until there
/// are any, the skeleton, and if they can't be read, the error state with
/// Try again. Pull down to read them again.
class YourGroupsScreen extends ConsumerWidget {
  const YourGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = tabOfPage(context);
    final groups = ref.watch(myGroupsProvider);
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.settingsBack,
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.youOn(tab.path)),
      ),
      body: LoadView(
        hasContent: groups.hasValue,
        failed: groups.hasError && !groups.hasValue,
        working: groups.isLoading,
        onRefresh: () => ref.refresh(myGroupsProvider.future),
        content: (context) => _YourGroupsList(
          groups: groups.requireValue,
          onOpen: (group) => _open(context, ref, group, tab.path),
        ),
        loading: (context) => const SkeletonList(),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: ErrorState(
                title: strings.yourGroupsLoadFailedTitle,
                message: strings.yourGroupsLoadFailedMessage,
                retrying: retrying,
                onRetry: onRetry,
              ),
            ),
        onRetry: () => ref.invalidate(myGroupsProvider),
      ),
    );
  }

  /// Selects [group], landing on its Group settings in [tabRoot]; when it
  /// is selected already, opens its Group settings.
  static void _open(
    BuildContext context,
    WidgetRef ref,
    GroupSummary group,
    String tabRoot,
  ) {
    final settings = AppRoutes.groupSettingsOn(tabRoot);
    if (!selectGroup(ref.read, group.groupId, landOn: settings)) {
      context.go(settings);
    }
  }
}

class _YourGroupsList extends StatelessWidget {
  const _YourGroupsList({required this.groups, required this.onOpen});

  final List<GroupSummary> groups;
  final void Function(GroupSummary group) onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space2,
                  AppSpacing.space1,
                  AppSpacing.space2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.space1,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        strings.yourGroupsTitle,
                        style: AppTextStyles.title1.copyWith(color: c.text),
                      ),
                    ),
                    Text(
                      strings.yourGroupsIntro,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              for (final (index, group) in groups.indexed)
                YourGroupCard(
                  group: group,
                  tint: GroupTileTint.forIndex(index),
                  onTap: () => onOpen(group),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
