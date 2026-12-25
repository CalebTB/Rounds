import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_of_page.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/top_bar/top_bar_text_button.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../groups/group_summary.dart';
import '../groups/my_groups.dart';
import '../member/member_skeleton.dart';
import '../money/money_providers.dart';
import '../one_offs/claim/open_web_answers.dart';
import '../one_offs/screen/one_off_settings_this.dart';
import 'you_page.dart';
import 'you_providers.dart';

/// Your profile (MvpYou), pushed inside the tab it was opened from, keeping
/// the tab bar: your initial in a tab's top bar, or your own row on Crew.
/// Its back names that tab; Edit, on the right, raises Edit profile.
///
/// Its Your groups row opens Your groups over it (Sprint 16). Inside a
/// one-off it also holds the one-off, with Mute and Leave (Caleb, Dec 12).
///
/// It reads your profile, your group and your pay links; until all three
/// are in it shows its skeleton, and if one fails, the error state with
/// Retry. Pull down to refresh.
class YouScreen extends ConsumerWidget {
  const YouScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = tabOfPage(context);
    final me = ref.watch(currentPersonProvider)?.id;
    final groupId = ref.watch(currentGroupIdProvider);
    final oneOffId = ref.watch(currentOneOffIdProvider);
    final profile = ref.watch(youProfileProvider);
    final group = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId));
    final links = me == null ? null : ref.watch(payLinksProvider(me));
    // Your groups' names, for its row and the line under your name. The
    // page doesn't wait for them: without them it reads as one group.
    final groups = ref.watch(myGroupsProvider);
    final reads = [profile, ?group, ?links];
    // With no group, only one-offs (Sprint 17), you are shown on your own.
    final member = me == null
        ? null
        : group == null
        ? CrewMember.onEvent(
            id: me,
            firstName: profile.value?.firstName ?? '',
            joinOrder: 0,
          )
        : group.value?.member(me);
    final hasContent =
        me != null &&
        links != null &&
        reads.every((read) => read.hasValue) &&
        member != null;
    void edit() => unawaited(context.push(AppRoutes.editProfile));

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: tab.label(strings),
        onBack: () => context.canPop() ? context.pop() : context.go(tab.path),
        actions: [
          if (hasContent)
            TopBarTextButton.confirm(label: strings.youEdit, onTap: edit),
        ],
      ),
      body: LoadView(
        hasContent: hasContent,
        failed: reads.any((read) => read.hasError && !read.hasValue),
        working: reads.any((read) => read.isLoading),
        onRefresh: () => _refresh(ref, groupId, me),
        content: (context) => YouPage(
          profile: profile.requireValue,
          me: member!,
          group: group?.requireValue,
          links: links!.requireValue,
          today: PhoneToday.of(
            ref.read(clockProvider),
            ref.read(phoneTimeZoneProvider),
          ).day,
          onEdit: edit,
          onOpenGroup: () => context.go(AppRoutes.groupSettingsOn(tab.path)),
          onOpenGroups: () => context.go(AppRoutes.youGroupsOn(tab.path)),
          onOpenSettings: () => context.go(AppRoutes.settingsOn(tab.path)),
          onWebAnswers: () => unawaited(openWebAnswers(context)),
          oneOff: oneOffId == null
              ? null
              : OneOffSettingsThis(key: ValueKey(oneOffId), eventId: oneOffId),
          groupNames: [
            for (final summary in groups.value ?? const <GroupSummary>[])
              summary.name,
          ],
        ),
        loading: (context) => const MemberSkeleton(money: true),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: ErrorState(
                title: strings.youLoadFailedTitle,
                message: strings.youLoadFailedMessage,
                retrying: retrying,
                onRetry: onRetry,
              ),
            ),
        onRetry: () => _retry(ref, groupId, me),
      ),
    );
  }

  /// Reads again whatever isn't here yet.
  static void _retry(WidgetRef ref, String? groupId, String? me) {
    if (!ref.read(youProfileProvider).hasValue) {
      ref.invalidate(youProfileProvider);
    }
    if (groupId != null && !ref.read(crewGroupProvider(groupId)).hasValue) {
      ref.invalidate(crewGroupProvider(groupId));
    }
    if (me != null && !ref.read(payLinksProvider(me)).hasValue) {
      ref.invalidate(payLinksProvider(me));
    }
  }

  static Future<void> _refresh(WidgetRef ref, String? groupId, String? me) =>
      Future.wait([
        ref.refresh(youProfileProvider.future),
        if (groupId != null) ref.refresh(crewGroupProvider(groupId).future),
        if (me != null) ref.refresh(payLinksProvider(me).future),
      ]);
}
