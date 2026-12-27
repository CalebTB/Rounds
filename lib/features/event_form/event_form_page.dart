import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/clock_time.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/photos/photo_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_copy.dart';
import '../events/event_draft.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../photos/cover/event_cover_picture.dart';
import '../photos/cover/pick_event_cover.dart';
import '../photos/data/photo_uploads.dart';
import 'close_event_form.dart';
import 'cost_per_person_sheet.dart';
import 'discard_sheet.dart';
import 'event_cover_row.dart';
import 'event_form.dart';
import 'event_form_action.dart';
import 'event_form_view.dart';
import 'event_form_words.dart';
import 'repeats_sheet.dart';
import 'where_sheet.dart';
import 'whos_it_for.dart';
import 'whos_it_for_field.dart';
import 'whos_it_for_sheet.dart';

/// The form under Create event's and Edit event's top bar: the fields
/// scroll, at MvpCreate's `space-4` margins, and the main button is pinned
/// under them, above the keyboard too (`PinnedActionBody`).
///
/// The fields come in this order, and the keyboard's next key and the
/// iPhone wheels' ‹ and › move along it (Sprint 1, decision 31): the
/// name, the day, the time, where (the place's name, then the address),
/// the note. The name's next key opens the day; ‹ on the day goes back to
/// the name; › on the time opens the Where sheet; the address's next key
/// closes it and puts the keyboard on the note. Android's own pickers have
/// no ‹ or ›.
///
/// A save that fails keeps everything and says so in a problem toast with
/// Retry, above the button. A save Edit isn't allowed to make calls
/// [onNotYours] instead, and one refused because the event was cancelled
/// meanwhile calls [onCancelledMeanwhile]. Edit's Cancel event row calls
/// [onCancelEvent].
///
/// Create shows Who's it for first when [whosItFor] offers a choice
/// (Sprint 16.5), opening on [circleId]; with a circle picked the button
/// reads "Send to" the circle. A circle gone by the time it sends puts it
/// back on the group, says so, and calls [onCircleGone].
///
/// Cancel ([EventFormPageState.cancel], reached with a `GlobalKey`) and
/// Android's back close it, to [closeTo] when nothing is under it. Once
/// something is typed or changed they ask first (decision 22). While it
/// sends or saves they do nothing.
class EventFormPage extends ConsumerStatefulWidget {
  const EventFormPage({
    super.key,
    required this.target,
    required this.label,
    required this.workingLabel,
    required this.hint,
    required this.onSaved,
    this.from,
    this.copyOf,
    this.onNotYours,
    this.onCancelledMeanwhile,
    this.onCancelEvent,
    this.whosItFor,
    this.circleId,
    this.onCircleGone,
    this.onOneOffSaved,
    this.closeTo = AppRoutes.home,
    this.day,
    this.maker,
    this.banner,
    this.onCantMake,
    this.time,
    this.contentTop = AppSpacing.space3,
  });

  final EventFormTarget target;

  /// What the form opens with: Edit's event as this phone's clock reads
  /// it. Null for an empty form. Read once, when the page opens.
  final EventDraft? from;

  /// What Do it again opens Create with: a past event's name, place,
  /// address and note, with no day or time. Null otherwise. Read once.
  final EventCopy? copyOf;

  /// The main button's label and its working label.
  final String label;
  final String workingLabel;

  /// The line under the button while the form isn't complete.
  final String hint;

  /// After a save, with the event's id.
  final ValueChanged<String> onSaved;

  /// Edit only: the server said this person can't change the event.
  final VoidCallback? onNotYours;

  /// Edit only: the server said the event is cancelled (RD015).
  final VoidCallback? onCancelledMeanwhile;

  /// Edit only: the Cancel event row at the bottom of the form.
  final VoidCallback? onCancelEvent;

  /// Create only: the group and the person's circles in it, or null while
  /// they load or couldn't be read.
  final WhosItFor? whosItFor;

  /// Create only: the circle it opens on, or null for the group. Read
  /// once.
  final String? circleId;

  /// Create only: the circle picked was gone when it sent.
  final VoidCallback? onCircleGone;

  /// Create only: just a guest list was sent, making the one-off with
  /// [eventId] and the title given (Sprint 17). Without it, [onSaved].
  final void Function(String eventId, String title)? onOneOffSaved;

  /// Where Cancel goes when the form was opened straight, with nothing
  /// under it.
  final String closeTo;

  /// Create only: the day it opens on, as Make it an event gives the
  /// headcount's (Chat piece 2). Not counted as a change. Read once.
  final CalendarDay? day;

  /// Create only: makes the event in place of `create_event`
  /// (`headcount_to_event`). Read once.
  final EventMaker? maker;

  /// Create only: over the fields, as V2CreateFromHeadcount's "4 people
  /// said In" banner.
  final Widget? banner;

  /// Create only, with [maker]: the event can't be made any more (it is
  /// already an event, closed, or nobody is In), with why.
  final ValueChanged<EventsProblem>? onCantMake;

  /// Create only: the time it opens on, as a chat message's Make an event
  /// gives the one it read (Chat piece 4). Not counted as a change. Read
  /// once.
  final ClockTime? time;

  /// Above the fields, under the top bar: `space-2` over a chat message's
  /// banner, as V2CreateFromChat has it.
  final double contentTop;

  @override
  ConsumerState<EventFormPage> createState() => EventFormPageState();
}

class EventFormPageState extends ConsumerState<EventFormPage> {
  bool _asking = false;
  late final EventForm _form;
  final _nameFocus = FocusNode();
  final _noteFocus = FocusNode();

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  /// The Date and Time rows and their group: an iPhone wheel opens from
  /// the row's own place, inside the form's `WheelRoom`, so the form makes
  /// room for it and keeps both rows above it.
  final _when = GlobalKey();
  final _dayRow = GlobalKey();
  final _timeRow = GlobalKey();

  BuildContext _from(GlobalKey row) => row.currentContext ?? context;

  @override
  void initState() {
    super.initState();
    _form = EventForm(
      target: widget.target,
      events: ref.read(eventsRepositoryProvider),
      zone: () => ref.read(phoneTimeZoneProvider),
      zoneName: () => ref.read(phoneZoneNameProvider).read(),
      ids: ref.read(idMakerProvider),
      from: widget.from,
      copyOf: widget.copyOf,
      circleId: widget.circleId,
      day: widget.day,
      time: widget.time,
      maker: widget.maker,
    );
    _forgetGoneCircle();
  }

  /// Create may open before the group is known; once it is, Send sends
  /// to it.
  @override
  void didUpdateWidget(EventFormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _form.target = widget.target;
    if (widget.whosItFor != oldWidget.whosItFor) _forgetGoneCircle();
  }

  /// Once the person's circles are read, a circle the form opened on that
  /// isn't among them is gone: it is for the group, as the row then shows.
  void _forgetGoneCircle() {
    final choices = widget.whosItFor;
    if (choices == null || choices.circle(_form.circleId) != null) return;
    // Not while the page is being built: the form redraws parts of it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.whosItFor?.circle(_form.circleId) == null) {
        _form.dropCircle();
      }
    });
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _noteFocus.dispose();
    _form.dispose();
    super.dispose();
  }

  /// The name as it was sent, trimmed.
  String get title => _form.title.text.trim();

  /// The form's own toasts, above its button.
  ToastController? get toasts => _toasts;

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  /// The Who's it for sheet.
  Future<void> _openWho() async {
    final choices = widget.whosItFor;
    if (choices == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await pickWhosItFor(
      context,
      choices: choices,
      pickedCircleId: _form.circleId,
      pickedWhoFor: _form.whoFor,
    );
    if (picked != null && mounted) _form.pickWho(picked);
  }

  /// The main button's label: "Create and share the link" for just a
  /// guest list (V2CreateOneOff); "Send to" the circle picked; a plain
  /// Send while the circle's name isn't known yet; else the screen's own,
  /// "Send to" the group, for the group plus guests too.
  String _label(AppLocalizations strings) {
    if (_form.makesOneOff) return strings.eventFormCreateAndShare;
    final circleId = _form.circleId;
    if (circleId == null) return widget.label;
    final circle = widget.whosItFor?.circle(circleId);
    return circle == null
        ? strings.eventFormSend
        : strings.whosItForSendTo(circle.name);
  }

  /// The day, on the phone's own picker. ‹ goes back to the name and ›
  /// on to the time.
  Future<void> _openDay() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final today = PhoneToday.of(
      ref.read(clockProvider),
      ref.read(phoneTimeZoneProvider),
    ).day;
    await pickEventDay(
      _from(_dayRow),
      around: _when.currentContext,
      day: _form.day?.toDateTime(),
      today: today.toDateTime(),
      onChanged: (picked) => _form.pickDay(CalendarDay.of(picked)),
      onPrevious: _nameFocus.requestFocus,
      onNext: _openTime,
    );
  }

  /// The time, on the phone's own picker, opening on the time now when
  /// there is none yet. ‹ goes back to the day and › on to where.
  Future<void> _openTime() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = ref
        .read(phoneTimeZoneProvider)
        .wallClock(ref.read(clockProvider).now());
    final time = _form.time;
    await pickEventTime(
      _from(_timeRow),
      around: _when.currentContext,
      time: time == null
          ? null
          : TimeOfDay(hour: time.hour, minute: time.minute),
      now: TimeOfDay(hour: now.hour, minute: now.minute),
      onChanged: (picked) =>
          _form.pickTime(ClockTime(picked.hour, picked.minute)),
      onPrevious: _openDay,
      onNext: _openWhere,
    );
  }

  /// The Where sheet, with the recent places of the group the event is
  /// for (places-1). Its address's next key goes on to the note.
  Future<void> _openWhere() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final onward = await showWhereSheet(context, _form, groupId: _groupId);
    if (onward && mounted) _noteFocus.requestFocus();
  }

  /// The group the event is for: Create's, unless it is just a guest
  /// list, which has none; Edit's event's own, once it is read.
  String? get _groupId => switch (widget.target) {
    NewEventIn(:final groupId) => _form.makesOneOff ? null : groupId,
    ChangesTo(:final eventId) =>
      ref.read(eventDetailProvider(eventId)).value?.event.groupId,
  };

  /// The Repeats sheet, its Every stepper up to `repeat_every_max`.
  Future<void> _openRepeats() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showRepeatsSheet(
      context,
      _form,
      everyMax: ref.read(eventLimitsProvider).value?.repeatEveryMax,
    );
  }

  /// The Event cover row's Add and Change (photos-2). Create picks one
  /// from the phone, held until the event is made. Edit's changes the
  /// event's own cover there and then, with the host's menu once it has
  /// one.
  Future<void> _chooseCover() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (widget.target case ChangesTo(:final eventId)) {
      return pickEventCover(
        // Inside the form's own toasts.
        _toastArea.currentContext ?? context,
        eventId: eventId,
      );
    }
    final photo = await pickCoverFromPhone(ref.read(photoPickerProvider));
    if (photo == null) return;
    final jpeg = await photo();
    if (mounted) _form.pickCover(jpeg);
  }

  /// That row, or null for a one-off's Edit.
  Widget? _coverRow() {
    switch (widget.target) {
      case NewEventIn():
        return ListenableBuilder(
          listenable: _form,
          builder: (context, _) {
            final jpeg = _form.cover;
            return EventCoverRow(
              picture: CoverLayers(
                layers: [if (jpeg != null) MemoryImage(jpeg)],
              ),
              picked: jpeg != null,
              onChoose: _chooseCover,
            );
          },
        );
      case ChangesTo(:final eventId):
        final groupId = ref.watch(
          eventDetailProvider(
            eventId,
          ).select((detail) => detail.value?.event.groupId),
        );
        return groupId == null
            ? null
            : EditedEventCoverRow(
                eventId: eventId,
                groupId: groupId,
                onChoose: _chooseCover,
              );
    }
  }

  /// The Cost per person sheet (money-1).
  Future<void> _openCost() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showCostPerPersonSheet(context, _form);
  }

  /// Cancel: closes the form, asking first when that would throw away
  /// something typed or changed. Keep editing leaves it as it was.
  Future<void> cancel() async {
    // While it sends or saves there is nothing to discard: it is on its
    // way. Cancel and Android's back wait for it.
    if (_asking || _form.saving) return;
    if (_form.hasEdits) {
      _asking = true;
      final discard = await askToDiscard(context, isNew: _form.isNew);
      _asking = false;
      if (!discard || !mounted) return;
    }
    closeEventForm(context, orElse: widget.closeTo);
  }

  Future<void> _save() async {
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final outcome = await _form.save();
    if (!mounted) return;
    // The event is there for its cover to go up to. It carries on in the
    // app's own queue, and the event opens with it on top (Motion 62).
    if ((outcome, _form.cover) case (EventSaved(:final eventId), final jpeg?)) {
      ref
          .read(photoUploadsProvider.notifier)
          .addCover(eventId, () async => jpeg);
    }
    switch (outcome) {
      case EventSaved(:final eventId)
          when _form.makesOneOff && widget.onOneOffSaved != null:
        widget.onOneOffSaved!(eventId, _form.title.text.trim());
      case EventSaved(:final eventId):
        widget.onSaved(eventId);
      case EventNotSaved(problem: EventsProblem.notFound)
          when widget.onNotYours != null:
        widget.onNotYours!();
      case EventNotSaved(problem: EventsProblem.notFound)
          when _form.isNew && _form.circleId != null:
        _form.dropCircle();
        widget.onCircleGone?.call();
        // Retry opens Who's it for again rather than sending: the event
        // now goes to the whole group, which the person should choose.
        _toasts?.show(
          AppToastMessage.problem(
            AppLocalizations.of(context).whosItForCircleGone,
            onRetry: _openWho,
          ),
        );
      case EventNotSaved(
            problem: final problem &&
                (EventsProblem.alreadyAnEvent ||
                    EventsProblem.headcountClosed ||
                    EventsProblem.nobodyIn),
          )
          when widget.onCantMake != null:
        widget.onCantMake!(problem);
      case EventNotSaved(problem: EventsProblem.cancelled)
          when widget.onCancelledMeanwhile != null:
        widget.onCancelledMeanwhile!();
      case EventNotSaved(:final problem):
        _toasts?.show(
          AppToastMessage.problem(
            eventSaveProblemWords(
              AppLocalizations.of(context),
              problem,
              isNew: _form.isNew,
            ),
            onRetry: _save,
          ),
        );
      case EventSaveSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final limits = ref.watch(eventLimitsProvider).value;
    // Only what reads the form listens to it, so a turn of a wheel
    // redraws the Date and Time rows and the button, not the whole page
    // under the wheel.
    return ListenableBuilder(
      listenable: _form,
      // Android's back asks as Cancel does. A save closes the form past it.
      builder: (context, page) => PopScope(
        canPop: !_form.hasEdits && !_form.saving,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) cancel();
        },
        child: page!,
      ),
      child: PinnedActionBody(
        margin: AppSpacing.space4,
        actionGap: AppSpacing.space3,
        contentTop: widget.contentTop,
        // Inside the body's toast host, so toasts rise above the button.
        content: ListenableBuilder(
          listenable: _form,
          builder: (context, fields) => AbsorbPointer(
            key: _toastArea,
            absorbing: _form.saving,
            child: fields,
          ),
          child: WheelRoom(
            child: EventFormView(
              whenKey: _when,
              dayRowKey: _dayRow,
              timeRowKey: _timeRow,
              form: _form,
              limits: limits,
              nameFocus: _nameFocus,
              noteFocus: _noteFocus,
              // Do it again's name is filled in: the day is what's left.
              nameKeyboardFirst: _form.isNew && widget.copyOf == null,
              banner: widget.banner,
              onNameNext: _openDay,
              onOpenDay: _openDay,
              onOpenTime: _openTime,
              onOpenWhere: _openWhere,
              onOpenRepeats: _openRepeats,
              // Make it an event's server function takes no estimate: the
              // host adds one on Edit event.
              onOpenCost: widget.maker == null ? _openCost : null,
              onCancelEvent: widget.onCancelEvent,
              cover: _coverRow(),
              who: switch (widget.whosItFor) {
                final choices? when _form.isNew && choices.offersChoice =>
                  ListenableBuilder(
                    listenable: _form,
                    builder: (context, _) => WhosItForField(
                      choices: choices,
                      circleId: _form.circleId,
                      whoFor: _form.whoFor,
                      onTap: _openWho,
                    ),
                  ),
                _ => null,
              },
            ),
          ),
        ),
        action: ListenableBuilder(
          listenable: _form,
          builder: (context, _) => EventFormAction(
            label: _label(AppLocalizations.of(context)),
            workingLabel: widget.workingLabel,
            working: _form.saving,
            onPressed: _form.ready ? _save : null,
            hint: _form.complete ? null : widget.hint,
          ),
        ),
      ),
    );
  }
}
