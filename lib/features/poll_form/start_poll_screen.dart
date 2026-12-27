import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/config/limits_providers.dart';
import '../../core/config/poll_limits.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../event_form/close_event_form.dart';
import '../events/events_providers.dart';
import 'poll_form_page.dart';
import 'poll_form_skeleton.dart';
import 'poll_from_crew_chat.dart';
import 'poll_from_message.dart';

/// Start a poll (MvpPollNew, MvpPollNewEmpty), from the New event sheet's
/// Poll the group: Cancel and "Find a date" in the top bar, the one form,
/// and "Send poll to The Usuals" pinned at the bottom. It rises over the
/// tab it was opened from and hides the tab bar ("The poll form hides the
/// tab bar"), as Create event does.
///
/// It opens empty, with the keyboard on the name. Send poll can be pressed
/// once there is a name and the fewest days, up to the most, from the
/// shared limits (`poll_min_days`, `poll_max_days`); until the limits are
/// read the form's skeleton shows, and if they can't be, the error state
/// with Try again. The most days is the group's own: 5, or 10 with
/// Rounds+ (limits-1, Builds 4; `group_limits`), which the form waits for
/// the first time and follows while it shows; if that can't be read it is
/// the shared 5. At the most the Add tile just goes, and nothing says why. Sending makes the poll for everyone in the group; then
/// the form closes and the new poll's page opens on the tab it was opened
/// from, Home or Events, as Create event's new event does.
///
/// Start a date poll opens it from a chat message ([fromMessage],
/// V2PollFromChat; Chat piece 4, Builds 6): the "From Dana's message"
/// banner, the name and the days the message names, for the chat's group.
/// Sending makes the poll as usual; then the form closes back to the chat
/// with the poll's id, for its line.
///
/// Start a date poll in the crew chat's + opens it for that crew
/// ([fromCrewChat]; Caleb, Dec 16, 2026): empty, with no banner. Sending
/// closes it back to the chat with the poll's id, for its card.
class StartPollScreen extends ConsumerStatefulWidget {
  const StartPollScreen({super.key, this.fromMessage, this.fromCrewChat})
    : assert(fromMessage == null || fromCrewChat == null, 'One or other');

  /// The chat message Start a date poll opened it from, or null.
  final PollFromMessage? fromMessage;

  /// The crew chat whose + opened it, or null.
  final PollFromCrewChat? fromCrewChat;

  @override
  ConsumerState<StartPollScreen> createState() => _StartPollScreenState();
}

class _StartPollScreenState extends ConsumerState<StartPollScreen> {
  final _page = GlobalKey<PollFormPageState>();

  void _cancel() {
    final page = _page.currentState;
    if (page == null) return closeEventForm(context);
    page.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final message = widget.fromMessage;
    final crewChat = widget.fromCrewChat;
    final groupId =
        message?.groupId ??
        crewChat?.groupId ??
        ref.watch(currentGroupIdProvider);
    final groupName = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value?.name;
    final load = ref.watch(pollLimitsProvider);
    final shared = load.value;
    final own = groupId == null
        ? null
        : ref.watch(groupLimitsProvider(groupId));
    // The first read of the group's own, so the form opens on its number.
    final waiting =
        own != null && own.isLoading && !own.hasValue && !own.hasError;
    final limits = shared == null || waiting
        ? null
        : PollLimits(
            minDays: shared.minDays,
            maxDays: own?.value?.pollMaxDays ?? shared.maxDays,
          );
    final screen = Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(title: strings.pollFormTitle, onCancel: _cancel),
        body: LoadView(
          hasContent: limits != null,
          failed: load.hasError && limits == null,
          working: load.isLoading || waiting,
          content: (context) => PollFormPage(
            key: _page,
            groupId: groupId,
            limits: limits!,
            label: groupName == null
                ? strings.pollFormSend
                : strings.pollFormSendTo(groupName),
            fromMessage: message,
            onSent: (eventId) => message == null && crewChat == null
                ? _opened(groupId, eventId)
                : _madeInChat(groupId, eventId),
          ),
          loading: (_) => const PollFormSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: ErrorState(
                  title: strings.pollFormLoadFailedTitle,
                  message: strings.eventFormLoadFailedMessage,
                  onRetry: onRetry,
                  retrying: retrying,
                ),
              ),
          onRetry: () => ref.invalidate(pollLimitsProvider),
        ),
      ),
    );
    if (groupId == null) return screen;
    return WhileShown(listen: liveGroupLimitsProvider(groupId), child: screen);
  }

  /// The poll is made from a chat message, or the crew chat's +: back to
  /// the chat with its id, which writes its line (Motion 45) or card.
  void _madeInChat(String? groupId, String eventId) {
    _readEventsAgain(groupId);
    // Past the form's own back, which asks first: it is sent.
    Navigator.of(context).pop<String>(eventId);
  }

  void _readEventsAgain(String? groupId) {
    if (groupId != null) {
      ref
        ..invalidate(upcomingEventsProvider(groupId))
        ..invalidate(hasAnyEventProvider(groupId));
    }
  }

  /// The new poll's page, in place of the form, on the tab under it. The
  /// tab's lists read the group's events again the next time they show.
  void _opened(String? groupId, String eventId) {
    _readEventsAgain(groupId);
    final router = GoRouter.of(context);
    final tab = UnderTheForm.tabRoot(router) == AppRoutes.events
        ? AppRoutes.events
        : AppRoutes.home;
    router.go(AppRoutes.eventOn(tab, eventId));
  }
}
