import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/clock_time.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/config/poll_limits.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event_form/close_event_form.dart';
import '../event_form/discard_sheet.dart';
import '../event_form/event_form.dart';
import '../event_form/event_form_action.dart';
import '../event_form/where_sheet.dart';
import '../poll/poll_providers.dart';
import 'poll_form.dart';
import 'poll_form_view.dart';
import 'poll_from_message.dart';
import 'poll_form_words.dart';

/// The form under Start a poll's top bar: the fields scroll, at
/// MvpPollNew's `space-4` margins, and Send poll is pinned under them,
/// above the keyboard too (`PinnedActionBody`), with the line under it:
/// what it needs until it can be pressed (MvpPollNewEmpty), then what
/// happens next (MvpPollNew).
///
/// The Add tile opens the phone's own date picker, from today on; on
/// iPhone the wheel opens from the tile inside the form's `WheelRoom`, and
/// the day it shows when it closes is offered. A day offered already is
/// offered once. The Time row opens the phone's own time picker, whose ›
/// goes on to Where.
///
/// A send that fails keeps everything and says so in a problem toast with
/// Retry, above the button. Cancel ([PollFormPageState.cancel], reached
/// with a `GlobalKey`) and Android's back close it, asking first once
/// something is typed or picked, as Create event does (decision 22). While
/// it sends they do nothing.
class PollFormPage extends ConsumerStatefulWidget {
  const PollFormPage({
    super.key,
    required this.groupId,
    required this.limits,
    required this.label,
    required this.onSent,
    this.fromMessage,
  });

  /// The selected group, the poll's group; null until it is known, when a
  /// send fails as not a member.
  final String? groupId;

  /// The fewest and most days.
  final PollLimits limits;

  /// Send poll's label, naming the group once it is known.
  final String label;

  /// After a send, with the new poll's id.
  final ValueChanged<String> onSent;

  /// The chat message Start a date poll opened it from (V2PollFromChat;
  /// Chat piece 4), or null. Its banner goes over the fields, `space-2`
  /// under the top bar, and its name, days (up to the most) and time fill
  /// them in, with a line under the days. Read once.
  final PollFromMessage? fromMessage;

  @override
  ConsumerState<PollFormPage> createState() => PollFormPageState();
}

class PollFormPageState extends ConsumerState<PollFormPage> {
  bool _asking = false;
  late final PollForm _form;
  final _nameFocus = FocusNode();
  final _noteFocus = FocusNode();

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  /// The days' card, the Add tile and the Time row: an iPhone wheel opens
  /// from its own place and keeps it above itself (`WheelRoom`).
  final _days = GlobalKey();
  final _add = GlobalKey();
  final _timeRow = GlobalKey();

  BuildContext _from(GlobalKey part) => part.currentContext ?? context;

  @override
  void initState() {
    super.initState();
    _form = PollForm(
      polls: ref.read(pollsRepositoryProvider),
      groupId: () => widget.groupId,
      zoneName: () => ref.read(phoneZoneNameProvider).read(),
      ids: ref.read(idMakerProvider),
      title: widget.fromMessage?.name,
      days: [...?widget.fromMessage?.days.take(widget.limits.maxDays)],
      time: widget.fromMessage?.time,
    );
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _noteFocus.dispose();
    _form.dispose();
    super.dispose();
  }

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  /// Another day, on the phone's own picker, from today on. It opens on
  /// the day after the last one offered, or today. On iPhone the day the
  /// wheel shows as it closes is offered.
  Future<void> _addDay() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_form.canAddDay(widget.limits)) return;
    final today = PhoneToday.of(
      ref.read(clockProvider),
      ref.read(phoneTimeZoneProvider),
    ).day;
    final days = _form.days;
    // A UTC midnight a day on: no daylight saving to move it.
    final opening = days.isEmpty
        ? today.toDateTime()
        : DateTime.utc(days.last.year, days.last.month, days.last.day + 1);
    DateTime? picked;
    await pickEventDay(
      _from(_add),
      around: _days.currentContext,
      day: opening,
      today: today.toDateTime(),
      onChanged: (day) => picked = day,
    );
    final chosen = picked;
    if (chosen == null || !mounted) return;
    _form.addDay(CalendarDay.of(chosen), widget.limits);
  }

  /// The name's next key: on to another day, or to the time once the
  /// most days are offered.
  void _nameNext() =>
      unawaited(_form.canAddDay(widget.limits) ? _addDay() : _openTime());

  /// The time, on the phone's own picker, opening on the time now when
  /// there is none yet. › goes on to where.
  Future<void> _openTime() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = ref
        .read(phoneTimeZoneProvider)
        .wallClock(ref.read(clockProvider).now());
    final time = _form.time;
    await pickEventTime(
      _from(_timeRow),
      around: _timeRow.currentContext,
      time: time == null
          ? null
          : TimeOfDay(hour: time.hour, minute: time.minute),
      now: TimeOfDay(hour: now.hour, minute: now.minute),
      onChanged: (picked) =>
          _form.pickTime(ClockTime(picked.hour, picked.minute)),
      onNext: _openWhere,
    );
  }

  /// The Where sheet, Create event's. Its address's next key goes on to
  /// the note.
  Future<void> _openWhere() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final onward = await showPlaceSheet(
      context,
      placeName: _form.placeName,
      address: _form.address,
    );
    if (onward && mounted) _noteFocus.requestFocus();
  }

  /// Cancel: closes the form, asking first when that would throw away
  /// something typed or picked. Keep editing leaves it as it was.
  Future<void> cancel() async {
    if (_asking || _form.saving) return;
    if (_form.hasEdits) {
      _asking = true;
      final discard = await askToDiscard(context, isNew: true);
      _asking = false;
      if (!discard || !mounted) return;
    }
    closeEventForm(context);
  }

  Future<void> _send() async {
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final outcome = await _form.send(widget.limits);
    if (!mounted) return;
    switch (outcome) {
      case EventSaved(:final eventId):
        widget.onSent(eventId);
      case EventNotSaved(:final problem):
        _toasts?.show(
          AppToastMessage.problem(
            pollSendProblemWords(AppLocalizations.of(context), problem),
            onRetry: _send,
          ),
        );
      case EventSaveSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limits = widget.limits;
    final eventLimits = ref.watch(eventLimitsProvider).value;
    return ListenableBuilder(
      listenable: _form,
      // Android's back asks as Cancel does. A send closes the form past it.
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
        contentTop: widget.fromMessage == null
            ? AppSpacing.space3
            : AppSpacing.space2,
        content: ListenableBuilder(
          listenable: _form,
          builder: (context, fields) => AbsorbPointer(
            key: _toastArea,
            absorbing: _form.saving,
            child: fields,
          ),
          child: WheelRoom(
            child: PollFormView(
              form: _form,
              pollLimits: limits,
              eventLimits: eventLimits,
              nameFocus: _nameFocus,
              noteFocus: _noteFocus,
              onNameNext: _nameNext,
              onAddDay: _addDay,
              onOpenTime: _openTime,
              onOpenWhere: _openWhere,
              daysKey: _days,
              addKey: _add,
              timeRowKey: _timeRow,
              fromMessage: widget.fromMessage,
            ),
          ),
        ),
        action: ListenableBuilder(
          listenable: _form,
          builder: (context, _) {
            final ready = _form.canSend(limits);
            return EventFormAction(
              label: widget.label,
              workingLabel: strings.eventFormSending,
              working: _form.saving,
              onPressed: ready ? _send : null,
              hint: ready
                  ? strings.pollFormSentNote
                  : strings.pollFormHint(limits.minDays, limits.maxDays),
            );
          },
        ),
      ),
    );
  }
}
