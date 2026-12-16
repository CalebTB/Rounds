import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../circles/circles_providers.dart';
import '../crew/crew_providers.dart';
import '../events/event_copy.dart';
import '../events/event_draft.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../groups/my_groups.dart';
import '../headcount/event_from_headcount.dart';
import '../headcount/headcount_going_banner.dart';
import '../headcount/headcount_providers.dart';
import '../one_offs/share_one_off_link.dart';
import 'close_event_form.dart';
import 'event_form.dart';
import 'event_form_page.dart';
import 'event_from_crew_chat.dart';
import 'event_from_message.dart';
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
///
/// Make it an event opens it from a crew chat's headcount ([fromHeadcount],
/// V2CreateFromHeadcount; Chat piece 2, Builds 13 and 14): the question as
/// the name, the headcount's day, its group, and over the fields "4 people
/// said In. They'll be marked Going. The other 5 get the invite." Who's it
/// for offers the group, its circles and the group plus guests, never
/// just a guest list. Sending calls `headcount_to_event`, so whoever sends
/// it hosts; then the form closes back to the crew chat with the event
/// made (Motion 43). Already an event, closed or nobody In closes it back
/// with why.
///
/// Make an event opens it from a chat message ([fromMessage],
/// V2CreateFromChat; Chat piece 4, Builds 5): the "From Sam's message"
/// banner over the fields, then the name, day and time the message names,
/// for the chat's group, and in an event's chat its circle. Who's it for
/// offers the group, its circles and the group plus guests, never just a
/// guest list, since the line goes in the group's chat. Sending makes the
/// event as usual, so whoever sends it hosts; then the form closes back to
/// the chat with the new event's id, for its line.
///
/// Make an event in the crew chat's + opens it for that crew
/// ([fromCrewChat]; Caleb, Dec 16, 2026): as usual, with no banner, and
/// Who's it for never offers just a guest list, since its card goes in the
/// group's chat. Sending closes it back to the chat with the event's id.
class NewEventScreen extends ConsumerStatefulWidget {
  const NewEventScreen({
    super.key,
    this.copyOf,
    this.circleId,
    this.fromHeadcount,
    this.fromMessage,
    this.fromCrewChat,
  }) : assert(copyOf == null || fromHeadcount == null, 'One or the other'),
       assert(fromMessage == null || copyOf == null, 'One or the other'),
       assert(fromMessage == null || fromHeadcount == null, 'One or other'),
       assert(
         fromCrewChat == null ||
             (copyOf == null && fromHeadcount == null && fromMessage == null),
         'The crew chat\'s + opens it on its own',
       );

  final EventCopy? copyOf;

  /// The headcount Make it an event opened it from, or null.
  final EventFromHeadcount? fromHeadcount;

  /// The chat message Make an event opened it from, or null.
  final EventFromMessage? fromMessage;

  /// The crew chat whose + opened it, or null.
  final EventFromCrewChat? fromCrewChat;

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
    final headcount = widget.fromHeadcount;
    final message = widget.fromMessage;
    final crewChat = widget.fromCrewChat;
    final groupId =
        headcount?.groupId ??
        message?.groupId ??
        crewChat?.groupId ??
        ref.watch(currentGroupIdProvider);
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
          copyOf: switch ((headcount, message)) {
            (final headcount?, _) => EventCopy(title: headcount.question),
            (_, EventFromMessage(:final name?)) => EventCopy(title: name),
            _ => widget.copyOf,
          },
          circleId: message == null ? widget.circleId : message.circleId,
          day: headcount?.day ?? message?.day,
          time: message?.time,
          maker: headcount == null ? null : _maker(headcount),
          banner: switch ((headcount, message)) {
            (final headcount?, _) => HeadcountGoingBanner(from: headcount),
            (_, final message?) => FromMessageBanner(
              text: message.text,
              authorName: message.authorName,
            ),
            _ => null,
          },
          contentTop: message == null ? AppSpacing.space3 : AppSpacing.space2,
          onCantMake: headcount == null ? null : _cantMake,
          whosItFor: groupName == null || circles == null
              ? null
              : WhosItFor(
                  groupName: groupName,
                  groupPlace: place < 0 ? 0 : place,
                  circles: circles,
                  offersGuestList:
                      headcount == null && message == null && crewChat == null,
                ),
          onCircleGone: () {
            if (groupId != null) ref.invalidate(groupCirclesProvider(groupId));
          },
          label: groupName == null
              ? strings.eventFormSend
              : strings.eventFormSendTo(groupName),
          workingLabel: strings.eventFormSending,
          hint: strings.eventFormSendHint,
          onSaved: (eventId) => switch ((headcount, message, crewChat)) {
            (final headcount?, _, _) => _made(groupId, headcount, eventId),
            (_, _?, _) || (_, _, _?) => _madeInChat(groupId, eventId),
            _ => _opened(groupId, eventId),
          },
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

  /// Makes the event from [headcount] (`headcount_to_event`).
  EventMaker _maker(EventFromHeadcount headcount) =>
      (
        EventDraft draft, {
        required PhoneTimeZone zone,
        String? zoneName,
        required String eventId,
        String? circleId,
        required bool guestsOn,
      }) => ref
          .read(headcountRepositoryProvider)
          .toEvent(
            headcount.headcountId,
            draft,
            zone: zone,
            zoneName: zoneName,
            eventId: eventId,
            circleId: circleId,
            guestsOn: guestsOn,
          );

  /// The headcount's event is made: back to the crew chat, which says so
  /// (Motion 43).
  void _made(String? groupId, EventFromHeadcount headcount, String eventId) {
    _readEventsAgain(groupId);
    final title = _page.currentState?.title ?? headcount.question;
    // Past the form's own back, which asks first: it is sent.
    Navigator.of(context).pop<HeadcountEventOutcome>(
      HeadcountEventMade(
        eventId: eventId,
        title: title,
        going: headcount.saidIn.length,
      ),
    );
  }

  /// The event is made from a chat message, or the crew chat's +: back to
  /// the chat with its id, which writes its line (Motion 45) or card.
  void _madeInChat(String? groupId, String eventId) {
    _readEventsAgain(groupId);
    // Past the form's own back, which asks first: it is sent.
    Navigator.of(context).pop<String>(eventId);
  }

  /// It can't be made any more: back to the crew chat, which says why.
  void _cantMake(EventsProblem problem) => GoRouter.of(
    context,
  ).pop<HeadcountEventOutcome>(HeadcountEventRefused(problem));

  void _readEventsAgain(String? groupId) {
    if (groupId != null) {
      ref
        ..invalidate(upcomingEventsProvider(groupId))
        ..invalidate(hasAnyEventProvider(groupId));
    }
  }

  /// The new event's page, in place of the form, on the tab under it. The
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
