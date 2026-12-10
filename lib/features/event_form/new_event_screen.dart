import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../circles/circles_providers.dart';
import '../crew/crew_providers.dart';
import '../events/event_copy.dart';
import '../events/events_providers.dart';
import '../groups/my_groups.dart';
import '../one_offs/share_one_off_link.dart';
import 'close_event_form.dart';
import 'event_form.dart';
import 'event_form_page.dart';
import 'whos_it_for.dart';

/// Create event (MvpCreate): Cancel and "New event" in the top bar, the
/// one form, and "Send to The Usuals" pinned at the bottom. It rises over
/// the tab it was opened from and hides the tab bar (set 3's build notes).
///
/// It opens empty, with the keyboard on the name, and Send can be pressed
/// once there is a name and a day (MvpCreateEmpty). Sending makes the
/// event for everyone in the group; then the form closes and the new
/// event's page opens (decision 6) on the tab Create was opened from, Home
/// or Events, so its back button goes back there. Cancel closes it, asking
/// first once something is typed (decision 22).
///
/// Do it again opens it filled in from a past event ([copyOf]): its name,
/// place, address and note, with the day and time to pick (Sprint 5,
/// decision 11). Then the keyboard waits, and Cancel asks first only once
/// something has changed.
///
/// Who's it for comes first once the person's circles in the group are
/// read (Sprint 16.5; from Sprint 17 with or without circles): the group,
/// one of the circles, the group plus guests, or just a guest list. New
/// event for a circle ([circleId], `?circle=`) opens on that circle. Just
/// a guest list sends with "Create and share the link": the one-off is
/// made, its link opens in the phone's share sheet, and the app switches
/// into it.
class NewEventScreen extends ConsumerStatefulWidget {
  const NewEventScreen({super.key, this.copyOf, this.circleId});

  final EventCopy? copyOf;

  /// The circle it opens on, or null for the group.
  final String? circleId;

  @override
  ConsumerState<NewEventScreen> createState() => _NewEventScreenState();
}

class _NewEventScreenState extends ConsumerState<NewEventScreen> {
  final _page = GlobalKey<EventFormPageState>();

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
    final circles = groupId == null
        ? null
        : ref.watch(groupCirclesProvider(groupId)).value;
    final groups = ref.watch(myGroupsProvider).value ?? const [];
    final place = groups.indexWhere((group) => group.groupId == groupId);
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: strings.eventFormNewTitle,
          onCancel: _cancel,
        ),
        body: EventFormPage(
          key: _page,
          target: NewEventIn(groupId),
          copyOf: widget.copyOf,
          circleId: widget.circleId,
          whosItFor: groupName == null || circles == null
              ? null
              : WhosItFor(
                  groupName: groupName,
                  groupPlace: place < 0 ? 0 : place,
                  circles: circles,
                ),
          onCircleGone: () {
            if (groupId != null) ref.invalidate(groupCirclesProvider(groupId));
          },
          label: groupName == null
              ? strings.eventFormSend
              : strings.eventFormSendTo(groupName),
          workingLabel: strings.eventFormSending,
          hint: strings.eventFormSendHint,
          onSaved: (eventId) => _opened(groupId, eventId),
          onOneOffSaved: _oneOffMade,
        ),
      ),
    );
  }

  /// Just a guest list made the one-off with [eventId] (Sprint 17): its
  /// link goes out through the phone's own share sheet, then the app
  /// switches into the one-off, on its Event tab, in place of the form.
  /// When the link didn't go out, a toast there says so, with Retry.
  Future<void> _oneOffMade(String eventId, String title) async {
    final strings = AppLocalizations.of(context);
    final read = ProviderScope.containerOf(context).read;
    final shared = await shareOneOffLink(
      read,
      eventId: eventId,
      title: title,
      strings: strings,
    );
    if (!mounted) return;
    final router = GoRouter.of(context);
    selectOneOff(ref.read, eventId);
    router.go(AppRoutes.oneOffEvent);
    if (shared) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => sayOneOffLinkNotShared(
        read,
        UnderTheForm.toasts(router),
        eventId: eventId,
        title: title,
        strings: strings,
      ),
    );
  }

  /// The new event's page, in place of the form, on the tab under it. The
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
