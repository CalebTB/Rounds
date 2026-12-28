import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../photos/data/photo_reads.dart';
import '../plus/manage/read_pass_again.dart';
import 'manage_controller.dart';
import 'manage_flows.dart';
import 'manage_member_body.dart';
import 'manage_owner_body.dart';
import 'manage_skeleton.dart';

/// Group settings (MvpManage, MvpManagePhoto, MvpManageMember): one screen
/// with the owner's rows or a member's (set 6 build notes). Pushed inside
/// the Crew tab from the group card, keeping the tab bar, with back to
/// Crew; or over Your profile or Settings in their tab, with back to them
/// ([back], Sprint 11). The boards draw no title; screen readers hear
/// "Group settings" as the screen's name.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// the error state with Try again (`LoadView`). Pull down to read it again
/// (Motion 13). After a change it is read again, so a transfer turns the
/// owner's rows into a member's.
class ManageScreen extends ConsumerWidget {
  const ManageScreen({super.key, this.back = _crew, this.groupId});

  /// What the back button reads: the page under this one.
  final String Function(AppLocalizations strings) back;

  /// The group to show: one of the person's groups, opened from Your
  /// groups without switching to it. Null for the selected group.
  final String? groupId;

  static String _crew(AppLocalizations strings) => strings.tabCrew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final shown = this.groupId;
    final groupId = shown ?? ref.watch(currentGroupIdProvider);
    if (shown != null) {
      // Left from here, or removed: back to the page under, as nothing
      // switches away from a group that isn't the selected one.
      ref.listen(setupGateProvider.select((s) => s.value?.groupIds), (
        before,
        now,
      ) {
        if (now != null && !now.contains(shown) && context.canPop()) {
          context.pop();
        }
      });
    }
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: back(strings),
        onBack: () => _back(context),
      ),
      body: Semantics(
        namesRoute: true,
        label: strings.manageTitle,
        child: groupId == null
            ? const ManageSkeleton()
            : _ManageLoad(key: ValueKey(groupId), groupId: groupId),
      ),
    );
  }

  /// Back to the screen under this one, or the Crew tab when nothing is
  /// under it.
  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.crew);
    }
  }
}

class _ManageLoad extends ConsumerWidget {
  const _ManageLoad({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final group = ref.watch(crewGroupProvider(groupId));
    final personId = ref.watch(currentPersonProvider)?.id;
    return LoadView(
      hasContent: group.hasValue && personId != null,
      failed: group.hasError && !group.hasValue,
      working: group.isLoading,
      onRefresh: () {
        // The album's row reads again too, keeping what it shows
        // meanwhile (photos-1).
        ref
          ..invalidate(groupOwedProvider(groupId))
          ..invalidate(photoAlbumProvider(groupId))
          ..invalidate(photosPassProvider(groupId));
        // And Rounds+ on top (plus-1).
        unawaited(readPassAgain(ref, groupId));
        return ref.refresh(crewGroupProvider(groupId).future);
      },
      content: (context) =>
          _ManageBody(group: group.requireValue, personId: personId!),
      loading: (context) => const ManageSkeleton(),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.manageLoadFailedTitle,
              message: strings.manageLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      onRetry: () => ref.invalidate(crewGroupProvider(groupId)),
    );
  }
}

/// The owner's rows or a member's, for [group] as [personId] sees it.
class _ManageBody extends ConsumerWidget {
  const _ManageBody({required this.group, required this.personId});

  final CrewGroup group;
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ManageFlows flows() => ManageFlows(context, ref, group: group);
    final work = ref.watch(manageControllerProvider);
    if (group.ownerId != personId) {
      return ManageMemberBody(
        group: group,
        leaving: work?.job == ManageJob.leave,
        onLeave: () => flows().leave(),
      );
    }
    return ManageOwnerBody(
      group: group,
      personId: personId,
      work: work,
      onRename: () => flows().rename(),
      onPhoto: () => flows().changePhoto(),
      onTransfer: () => flows().transfer(personId),
      onRemove: (member) => flows().remove(member),
      onDelete: () => flows().delete(),
      owed: ref.watch(groupOwedProvider(group.id)).value ?? false,
    );
  }
}
