import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../event_form/close_event_form.dart';
import '../events/events_providers.dart';
import 'poll_form_page.dart';
import 'poll_form_skeleton.dart';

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
/// with Try again. Sending makes the poll for everyone in the group; then
/// the form closes and the new poll's page opens on the tab it was opened
/// from, Home or Events, as Create event's new event does.
class StartPollScreen extends ConsumerStatefulWidget {
  const StartPollScreen({super.key});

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
    final groupId = ref.watch(currentGroupIdProvider);
    final groupName = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value?.name;
    final load = ref.watch(pollLimitsProvider);
    final limits = load.value;
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(title: strings.pollFormTitle, onCancel: _cancel),
        body: LoadView(
          hasContent: limits != null,
          failed: load.hasError && limits == null,
          working: load.isLoading,
          content: (context) => PollFormPage(
            key: _page,
            groupId: groupId,
            limits: limits!,
            label: groupName == null
                ? strings.pollFormSend
                : strings.pollFormSendTo(groupName),
            onSent: (eventId) => _opened(groupId, eventId),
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
  }

  /// The new poll's page, in place of the form, on the tab under it. The
  /// tab's lists read the group's events again the next time they show.
  void _opened(String? groupId, String eventId) {
    if (groupId != null) {
      ref
        ..invalidate(upcomingEventsProvider(groupId))
        ..invalidate(hasAnyEventProvider(groupId));
    }
    final router = GoRouter.of(context);
    final tab = UnderTheForm.tabRoot(router) == AppRoutes.events
        ? AppRoutes.events
        : AppRoutes.home;
    router.go(AppRoutes.eventOn(tab, eventId));
  }
}
