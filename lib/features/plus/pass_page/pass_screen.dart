import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/group_limits_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../../events/events_providers.dart';
import '../../photos/data/photo_reads.dart';
import '../manage/read_pass_again.dart';
import '../pass/group_pass.dart';
import '../pass/pass_providers.dart';
import 'pass_skeleton.dart';
import 'pass_title.dart';
import 'pass_view.dart';

/// A group's Rounds+ pass (V2PlusPass; plus-1 Part C), pushed over the
/// Group settings that opened it (`AppRoutes.passOver`), keeping the tab
/// bar, with back to Group settings.
///
/// The first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`); from Group settings
/// the pass is there already. Pull down to read it again.
///
/// It is for a group that has Rounds+. Once it has ended the page goes
/// back to Group settings, where the yellow line says so; it keeps what it
/// showed on the way out.
class PassScreen extends ConsumerWidget {
  const PassScreen({super.key, this.groupId});

  /// The group Your groups opened, or null for the selected one, as in
  /// `ManageScreen`.
  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = this.groupId ?? ref.watch(currentGroupIdProvider);
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.manageTitle,
        onBack: () => _back(context),
      ),
      body: Semantics(
        namesRoute: true,
        label: PassTitle.wordsOf(context),
        child: groupId == null
            ? const PassSkeleton()
            : WhileShown(
                listen: liveGroupPassProvider(groupId),
                child: _PassLoad(key: ValueKey(groupId), groupId: groupId),
              ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.crew);
    }
  }
}

class _PassLoad extends ConsumerStatefulWidget {
  const _PassLoad({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<_PassLoad> createState() => _PassLoadState();
}

class _PassLoadState extends ConsumerState<_PassLoad> {
  /// The pass while it was on, the last there was.
  GroupPass? _shown;

  @override
  Widget build(BuildContext context) {
    final groupId = widget.groupId;
    final strings = AppLocalizations.of(context);
    final read = ref.watch(groupPassProvider(groupId));
    final group = ref.watch(crewGroupProvider(groupId));
    final hasPlus = ref.watch(groupHasPlusProvider(groupId)).value ?? false;
    final pass = read.value;
    if (pass != null && pass.state.isOn) _shown = pass;
    // Both say so: right after a purchase one can still hold the answer
    // from before it.
    final ended = pass != null && !pass.state.isOn && !hasPlus;
    if (ended && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _leave());
    }
    final shown = _shown;
    final name = group.value?.name;
    return LoadView(
      hasContent: shown != null && name != null,
      failed:
          (read.hasError && shown == null) || (group.hasError && name == null),
      working: read.isLoading || group.isLoading,
      onRefresh: () async {
        ref
          ..invalidate(photoAlbumProvider(groupId))
          ..invalidate(pastEventsProvider(groupId));
        await readPassAgain(ref, groupId);
      },
      content: (context) =>
          PassView(groupId: groupId, groupName: name!, pass: shown!),
      loading: (context) => const PassSkeleton(),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.plusPassLoadFailedTitle,
              message: strings.plusPassLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      onRetry: () {
        if (group.hasError) ref.invalidate(crewGroupProvider(groupId));
        if (read.hasError) retryPass(ref, groupId);
      },
    );
  }

  /// Back to Group settings, once: not while something is over the page,
  /// or it is on its way already.
  void _leave() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    PassScreen._back(context);
  }
}
