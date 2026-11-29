import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_list.dart';
import 'crew_providers.dart';
import 'crew_skeleton.dart';

/// The Crew tab (MvpCrew, MvpCrewSolo): "Crew" pinned in the top bar with
/// your avatar, then the group and everyone in it.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// shows the error state with Try again (`LoadView`). Pull down to refresh
/// (Motion 13): the list stays while it refreshes, and when that fails or
/// gives up a toast says so (decision 12); on the error state a pull down
/// tries again, as on Home. Group settings and the Birthdays strip wait
/// (Sprint 1's "Not yet").
class CrewScreen extends ConsumerWidget {
  const CrewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabCrew,
        actions: const [AccountButton()],
      ),
      body: groupId == null
          ? const CrewSkeleton()
          : _CrewBody(key: ValueKey(groupId), groupId: groupId),
    );
  }
}

class _CrewBody extends ConsumerWidget {
  const _CrewBody({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final crew = ref.watch(crewGroupProvider(groupId));
    final personId = ref.watch(currentPersonProvider)?.id;
    final scroll = ref.watch(tabScrollProvider(AppRoutes.crew));
    return LoadView(
      hasContent: crew.hasValue,
      failed: crew.hasError,
      working: crew.isLoading,
      onRefresh: () => ref.refresh(crewGroupProvider(groupId).future),
      content: (context) => CrewList(
        group: crew.requireValue,
        personId: personId,
        controller: scroll,
        onInvite: () => context.go(AppRoutes.crewInvite),
      ),
      loading: (context) => const CrewSkeleton(),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.crewLoadFailedTitle,
              message: strings.crewLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      onRetry: () => ref.invalidate(crewGroupProvider(groupId)),
    );
  }
}
