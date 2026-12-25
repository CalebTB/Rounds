import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/config/limits_providers.dart';
import '../../../core/connectivity/connectivity_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../events/events_providers.dart';
import '../one_offs_failure.dart';
import '../one_offs_providers.dart';
import 'make_round_controller.dart';
import 'round_crossfade.dart';
import 'round_invite_share.dart';
import 'round_people.dart';
import 'round_who_list.dart';

/// Make it a round's New group (V2RoundGroup, Sprint 17), risen over a
/// finished one-off from its sheet: Cancel and "New group" on top, the
/// group's name (with the group name limit), "Who's in" with everyone who
/// came, its host as Owner, friends with accounts "Has Rounds" and web
/// guests "Gets the link", the line saying what happens, and Start the
/// group pinned at the bottom.
///
/// Start the group makes it (`make_round`) and the app is in it. Then, in
/// place (Motion 28), the heading reads "Members", each row's word turns
/// to Member or Invite sent one after the other, and the button to "Open
/// Game night crew"; with anyone to send it to, the phone's share sheet
/// opens with the group's invite link. Open, Cancel or back go to the new
/// group's Home.
///
/// Who came loads with the list's skeleton, and when it can't be read the
/// error state offers Try again. Offline, Start the group waits.
class MakeRoundScreen extends ConsumerStatefulWidget {
  const MakeRoundScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<MakeRoundScreen> createState() => _MakeRoundScreenState();
}

class _MakeRoundScreenState extends ConsumerState<MakeRoundScreen> {
  final _name = TextEditingController();
  final _shareKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _open() => context.go(AppRoutes.home);

  void _cancel() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(AppRoutes.oneOffEvent);
    }
  }

  Future<void> _start(List<RoundPerson> people) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final controller = ref.read(makeRoundProvider(widget.eventId).notifier);
    final name = _name.text.trim();
    await controller.start(name);
    if (!mounted) return;
    final state = ref.read(makeRoundProvider(widget.eventId));
    final groupId = state.groupId;
    if (groupId == null) {
      final problem = state.problem;
      if (problem != null && problem != OneOffsProblem.refused) {
        toasts?.show(
          AppToastMessage.problem(
            strings.roundStartFailed,
            onRetry: () => unawaited(_start(people)),
          ),
        );
      }
      return;
    }
    if (people.any((one) => one.join == RoundJoin.getsLink)) {
      await shareRoundInvite(
        context,
        groupId: groupId,
        groupName: name,
        origin: _originOf(_shareKey),
      );
    }
  }

  static Rect? _originOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final eventId = widget.eventId;
    final people = ref.watch(eventPeopleProvider(eventId));
    final detail = ref.watch(eventDetailProvider(eventId));
    final me = ref.watch(currentPersonProvider)?.id;
    final start = ref.watch(makeRoundProvider(eventId));
    final online = ref.watch(isOnlineProvider).value ?? true;
    final max = ref.watch(nameLimitsProvider).value?.groupName;
    final failed =
        (people.hasError && !people.hasValue) ||
        (detail.hasError && !detail.hasValue);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        start.started ? _open() : _cancel();
      },
      child: Scaffold(
        body: AppScreen(
          topBar: AppTopBar.form(
            title: strings.roundGroupTitle,
            onCancel: start.started ? _open : _cancel,
          ),
          body: LoadView(
            hasContent: people.hasValue && detail.hasValue && me != null,
            failed: failed,
            working: people.isLoading || detail.isLoading,
            content: (context) {
              final came = roundPeople(people.requireValue, me!);
              final title = detail.requireValue.event.title;
              final name = _name.text.trim();
              final ready = name.isNotEmpty && online && !start.working;
              return PinnedActionBody(
                margin: AppSpacing.space4,
                actionGap: AppSpacing.space3,
                content: RoundWhoList(
                  nameField: AppTextField(
                    label: strings.joinGroupNameLabel,
                    controller: _name,
                    enabled: !start.started && !start.working,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    maxLength: max,
                    errorText: start.problem == OneOffsProblem.refused
                        ? strings.joinGroupNameRefused
                        : null,
                    onSubmitted: (_) {
                      if (ready) unawaited(_start(came));
                    },
                  ),
                  people: came,
                  eventTitle: title,
                  started: start.started,
                ),
                action: KeyedSubtree(
                  key: _shareKey,
                  child: RoundCrossfade(
                    value: start.started,
                    child: start.started
                        ? AppButton(
                            label: strings.roundGroupOpen(name),
                            onPressed: _open,
                          )
                        : AppButton(
                            label: strings.roundGroupStart,
                            loading: start.working,
                            loadingLabel: strings.roundGroupStarting,
                            onPressed: ready ? () => _start(came) : null,
                          ),
                  ),
                ),
              );
            },
            loading: (context) => const Padding(
              padding: EdgeInsets.all(AppSpacing.space4),
              child: SkeletonList(rows: 4),
            ),
            failure: (context, {required onRetry, required retrying}) =>
                AppCenteredBody(
                  child: ErrorState(
                    title: strings.roundGroupLoadFailedTitle,
                    message: strings.roundGroupLoadFailedMessage,
                    retrying: retrying,
                    onRetry: onRetry,
                  ),
                ),
            onRetry: () {
              if (!people.hasValue) {
                ref.invalidate(eventPeopleProvider(eventId));
              }
              if (!detail.hasValue) {
                ref.invalidate(eventDetailProvider(eventId));
              }
            },
          ),
        ),
      ),
    );
  }
}
