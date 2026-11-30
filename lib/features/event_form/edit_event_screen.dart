import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_detail.dart';
import '../events/event_draft.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../event/cancel_event_flow.dart';
import 'close_event_form.dart';
import 'event_form.dart';
import 'event_form_page.dart';
import 'event_form_skeleton.dart';

/// Edit event (MvpEdit), from the host's More menu: Cancel and "Edit
/// event" in the top bar, the create form filled in from the event, its
/// day and time as this phone's clock reads them, and "Save changes"
/// pinned at the bottom, which can be pressed once something has changed.
/// It rises over the event page and hides the tab bar.
///
/// While the event is read it shows the form's skeleton, and if that
/// fails the error state with Try again. Saving closes it, back to the
/// event page, which reads the event again and shows the change. Cancel
/// closes it, asking first once something has changed (decision 22).
///
/// Only the host reaches it (decision 11), and only the host may save
/// (the server says no to anyone else). If the event turns out not to be
/// this person's to change, the form closes and the event page says so in
/// a problem toast, its Retry loading the page again.
///
/// Cancel event, the row at the bottom (MvpEditCancel; Sprint 5, decision
/// 9), asks first as the More menu's does; once the event is cancelled the
/// form closes, and the event page shows it cancelled and says so in a
/// toast. A save refused because the event was cancelled meanwhile closes
/// the form the same way, saying the changes weren't saved; a cancelled
/// event opened here closes at once.
class EditEventScreen extends ConsumerStatefulWidget {
  const EditEventScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends ConsumerState<EditEventScreen> {
  /// What the form opens with, kept from the first read: reading the event
  /// again, after a save, never refills or replaces the form.
  EventDraft? _from;
  bool _leaving = false;
  final _page = GlobalKey<EventFormPageState>();

  /// Cancel: through the form, which asks first once something has changed
  /// (decision 22); with no form yet, straight back.
  void _cancel() {
    final page = _page.currentState;
    if (page == null) return closeEventForm(context, orElse: _eventPage);
    page.cancel();
  }

  String get _id => widget.eventId;

  /// Where Cancel and Save go back to when nothing is under the form.
  String get _eventPage => AppRoutes.eventOn(AppRoutes.home, _id);

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      eventDetailProvider(_id),
      (_, load) => _check(load),
      fireImmediately: true,
    );
  }

  /// Fills the form from the event's first read, as this phone's clock
  /// reads its day and time. Leaves once the event turns out not to be
  /// this person's to change: they can't read it any more, or they aren't
  /// its host.
  void _check(AsyncValue<EventDetail> load) {
    if (_leaving) return;
    final detail = load.value;
    if (detail != null && _hosts(detail) && detail.event.isCancelled) {
      if (_from != null) return;
      _leaving = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _wasCancelled(saving: false);
      });
      return;
    }
    if (detail != null && _hosts(detail)) {
      _from ??= EventDraft.fromEvent(
        detail.event,
        ref.read(phoneTimeZoneProvider),
      );
      return;
    }
    final error = load.error;
    final gone =
        detail == null &&
        error is EventsFailure &&
        error.problem == EventsProblem.notFound;
    if (!gone && detail == null) return;
    _leaving = true;
    // Not while the screen is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notYours(saving: false);
    });
  }

  bool _hosts(EventDetail detail) =>
      detail.event.isHostedBy(ref.read(currentPersonProvider)?.id);

  /// Closes the form, and on the event page underneath says why, with
  /// Retry to read the event again. The page reads it again now too, so
  /// it shows what is true.
  ///
  /// [saving] when it was a save the server refused, so the toast says the
  /// changes weren't saved; opened by someone who isn't the host, nothing
  /// was typed, and it says only who can edit.
  void _notYours({required bool saving}) {
    _leaving = true;
    final toasts = UnderTheForm.toasts(GoRouter.of(context));
    final strings = AppLocalizations.of(context);
    final message = saving
        ? strings.eventFormNotYours
        : strings.eventFormOnlyHost;
    final container = ProviderScope.containerOf(context);
    void reload() => container.invalidate(eventDetailProvider(_id));
    reload();
    closeEventForm(context, orElse: _eventPage);
    toasts?.show(AppToastMessage.problem(message, onRetry: reload));
  }

  /// Closes the form over an event that turned out to be cancelled, and
  /// says so on the event page, which reads it again. [saving] when a save
  /// was refused (RD015).
  void _wasCancelled({required bool saving}) {
    _leaving = true;
    final toasts = UnderTheForm.toasts(GoRouter.of(context));
    final strings = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context);
    void reload() => container.invalidate(eventDetailProvider(_id));
    reload();
    closeEventForm(context, orElse: _eventPage);
    toasts?.show(
      AppToastMessage.problem(
        saving
            ? strings.eventFormCancelledRefused
            : strings.eventCancelledBannerNoHost,
        onRetry: reload,
      ),
    );
  }

  /// Cancel event: asks, and once it is cancelled closes the form, back
  /// to the event page, which says so. A cancel that fails says why above
  /// the form's button.
  void _cancelEvent() {
    final event = ref.read(eventDetailProvider(_id)).value?.event;
    if (event == null || _leaving) return;
    final router = GoRouter.of(context);
    unawaited(
      askAndCancelEvent(
        context,
        event: event,
        problemToasts: _page.currentState?.toasts,
        doneToasts: () => UnderTheForm.toasts(router),
        onCancelled: () {
          _leaving = true;
          if (mounted) closeEventForm(context, orElse: _eventPage);
        },
      ),
    );
  }

  /// Back to the event page, which reads the event again and shows the
  /// change, as do the lists of the group's events.
  void _saved(String eventId) {
    final groupId = ref.read(eventDetailProvider(eventId)).value?.event.groupId;
    ref.invalidate(eventDetailProvider(eventId));
    if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
    closeEventForm(context, orElse: _eventPage);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final load = ref.watch(eventDetailProvider(_id));
    final from = _from;
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: strings.eventFormEditTitle,
          onCancel: _cancel,
        ),
        body: LoadView(
          hasContent: from != null,
          failed: load.hasError && from == null && !_leaving,
          working: load.isLoading,
          content: (context) => EventFormPage(
            key: _page,
            target: ChangesTo(_id),
            closeTo: _eventPage,
            from: from,
            label: strings.eventFormSave,
            workingLabel: strings.eventFormSaving,
            hint: strings.eventFormSaveHint,
            onSaved: _saved,
            onNotYours: () => _notYours(saving: true),
            onCancelledMeanwhile: () => _wasCancelled(saving: true),
            onCancelEvent: _cancelEvent,
          ),
          loading: (_) => const EventFormSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: ErrorState(
                  title: strings.eventFormLoadFailedTitle,
                  message: strings.eventFormLoadFailedMessage,
                  onRetry: onRetry,
                  retrying: retrying,
                ),
              ),
          onRetry: () => ref.invalidate(eventDetailProvider(_id)),
        ),
      ),
    );
  }
}
