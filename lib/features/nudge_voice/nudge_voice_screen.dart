import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/config/group_shows_plus.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import 'nudge_voice.dart';
import 'nudge_voice_providers.dart';
import 'nudge_voice_skeleton.dart';
import 'nudge_voice_view.dart';

/// Nudge voice (V2NudgeVoice; plus-2 Part A2): the owner of a group with
/// Rounds+ picks how its nudges sound. Pushed over the Group settings that
/// opened it (`AppRoutes.nudgeVoiceOver`), keeping the tab bar, with back to
/// there.
///
/// A tap picks and saves at once. If it can't be saved, the check and the
/// samples go back and a toast says so, with Retry (V2NudgeVoiceFailed).
///
/// Once the group's Rounds+ has ended, or someone else owns it, the page
/// goes back to Group settings, where its row has gone too: nobody else
/// ever sees it (hidden-plan.md). It keeps what it showed on the way out.
class NudgeVoiceScreen extends ConsumerWidget {
  const NudgeVoiceScreen({super.key, this.groupId});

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
        onBack: () => context.pop(),
      ),
      body: Semantics(
        namesRoute: true,
        label: strings.nudgeVoiceTitle,
        child: groupId == null
            ? const NudgeVoiceSkeleton(groupName: null)
            : WhileShown(
                listen: liveGroupLimitsProvider(groupId),
                child: _Load(key: ValueKey(groupId), groupId: groupId),
              ),
      ),
    );
  }
}

class _Load extends ConsumerStatefulWidget {
  const _Load({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<_Load> createState() => _LoadState();
}

class _LoadState extends ConsumerState<_Load> {
  /// The voice while it was this person's to pick.
  NudgeVoice? _voice;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final groupId = widget.groupId;
    final personId = ref.watch(currentPersonProvider)?.id;
    final plus = ref.watch(groupShowsPlusProvider(groupId)).value;
    final group = ref.watch(crewGroupProvider(groupId));
    final crew = group.value;
    final notTheirs =
        plus == false || (crew != null && crew.ownerId != personId);
    if (notTheirs) {
      // Only while it shows: behind another tab it leaves when that tab is
      // back, so the page in front stays.
      if (TickerMode.valuesOf(context).enabled) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _leave());
      }
      return _page(crew, personId);
    }
    // A free group's voice is never asked for.
    final voice = plus == null ? null : ref.watch(nudgeVoiceProvider(groupId));
    _voice = voice?.value ?? _voice;
    final failed =
        (group.hasError && crew == null) ||
        (voice != null && voice.hasError && !voice.hasValue);
    return LoadView(
      hasContent: crew != null && _voice != null,
      failed: failed,
      working: group.isLoading || (voice?.isLoading ?? false),
      onRefresh: () => Future.wait([
        ref.refresh(crewGroupProvider(groupId).future),
        ref.refresh(nudgeVoiceProvider(groupId).future),
      ]),
      content: (context) => _page(crew, personId),
      loading: (context) => NudgeVoiceSkeleton(groupName: crew?.name),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.nudgeVoiceLoadFailedTitle,
              message: strings.nudgeVoiceLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      onRetry: () => ref
        ..invalidate(crewGroupProvider(groupId))
        ..invalidate(nudgeVoiceProvider(groupId)),
    );
  }

  Widget _page(CrewGroup? group, String? personId) {
    final voice = _voice;
    if (group == null || voice == null) {
      return NudgeVoiceSkeleton(groupName: group?.name);
    }
    return NudgeVoiceView(
      groupName: group.name,
      firstName: group.member(personId ?? '')?.firstName ?? '',
      voice: voice,
      onPick: (voice) => unawaited(_pick(voice)),
    );
  }

  Future<void> _pick(NudgeVoice voice) async {
    // Read before the wait: the person may be back in Group settings, or
    // further, when it fails, and Retry can come later still. The last
    // pick's toast goes, so its Retry can't undo this one.
    final toasts = ToastHost.maybeOf(context)?..hide();
    final message = AppLocalizations.of(context).nudgeVoiceFailed;
    final container = ProviderScope.containerOf(context, listen: false);
    final provider = nudgeVoiceProvider(widget.groupId);
    Future<void> send(NudgeVoice voice) async {
      final unsaved = await container.read(provider.notifier).pick(voice);
      if (unsaved == null) return;
      toasts?.show(
        AppToastMessage.problem(
          message,
          onRetry: () => unawaited(send(unsaved)),
        ),
      );
    }

    await send(voice);
  }

  /// Back to Group settings, once: not again while it is already on its
  /// way.
  void _leave() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.of(context).pop();
  }
}
