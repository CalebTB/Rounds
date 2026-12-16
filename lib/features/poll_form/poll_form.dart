import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show TextEditingController;

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import '../../core/config/poll_limits.dart';
import '../../core/ids/id_maker.dart';
import '../../core/theme/theme.dart';
import '../event_form/event_form.dart';
import '../events/events_failure.dart';
import '../poll/poll_draft.dart';
import '../poll/polls_repository.dart';

/// Start a poll's form (MvpPollNew): the name, the days to offer, the one
/// time for every day, where, the note, and the send.
///
/// Send poll can be pressed once the draft has a name and between the
/// limits' fewest and most days ([canSend]); the Add tile goes at the most
/// ([canAddDay]). A day picked twice is offered once, and the days stay in
/// order, earliest first. A send ends as Create event's does
/// ([EventSaveOutcome]), with the new poll's id.
///
/// Opened from a chat message's Start a date poll (Chat piece 4), it
/// starts with the [title], [days] and [time] read from it, which Cancel
/// doesn't count as something typed or picked.
class PollForm extends ChangeNotifier {
  PollForm({
    required PollsRepository polls,
    required String? Function() groupId,
    required Future<String?> Function() zoneName,
    required IdMaker ids,
    String? title,
    List<CalendarDay> days = const [],
    ClockTime? time,
  }) : _polls = polls,
       _groupId = groupId,
       _zoneName = zoneName,
       _ids = ids,
       _newEventId = ids.newId(),
       _openedTitle = title ?? '',
       _openedDays = days.toSet().toList()..sort(),
       _openedTime = time,
       _time = time {
    this.title.text = _openedTitle;
    _days.addAll(_openedDays);
    for (final typed in [this.title, note, placeName, address]) {
      typed.addListener(notifyListeners);
    }
  }

  final PollsRepository _polls;

  /// The selected group's id when the poll is sent: the poll goes to it.
  final String? Function() _groupId;

  /// The phone's zone's name when the poll is sent: the server joins each
  /// day and the time in it, so every phone reads the same moment.
  final Future<String?> Function() _zoneName;
  final IdMaker _ids;

  /// The new poll's id, picked as the form opens and sent with every Send
  /// and Retry, so a send that seemed to fail and is sent again makes one
  /// poll (as Create event's, decision 23). Picked afresh only when the
  /// server says another event has it.
  String _newEventId;

  final title = TextEditingController();
  final note = TextEditingController();
  final placeName = TextEditingController();
  final address = TextEditingController();

  final _days = <CalendarDay>[];
  ClockTime? _time;

  /// What it opened with, from a chat message: not edits.
  final String _openedTitle;
  final List<CalendarDay> _openedDays;
  final ClockTime? _openedTime;
  bool _saving = false;
  bool _disposed = false;

  /// The days offered, earliest first, none twice.
  List<CalendarDay> get days => List.unmodifiable(_days);

  /// The time on the phone's clock for every day, or null for none.
  ClockTime? get time => _time;
  bool get saving => _saving;

  /// The place's name and the address as they will be sent, trimmed, or
  /// null when left empty: what the Where field shows.
  String? get placeShown => _shown(placeName.text);
  String? get addressShown => _shown(address.text);

  /// What would be sent now.
  PollDraft get draft => PollDraft(
    title: title.text,
    days: _days,
    time: _time,
    note: note.text,
    placeName: placeName.text,
    address: address.text,
  );

  /// Whether Send poll can be pressed, within [limits].
  bool canSend(PollLimits limits) =>
      draft.canSend(minDays: limits.minDays, maxDays: limits.maxDays);

  /// Whether another day can be offered: the Add tile shows until the
  /// most.
  bool canAddDay(PollLimits limits) => _days.length < limits.maxDays;

  /// Whether Cancel would throw something away, so it asks first.
  bool get hasEdits =>
      title.text.trim() != _openedTitle.trim() ||
      [note, placeName, address].any((typed) => typed.text.trim() != '') ||
      !listEquals(_days, _openedDays) ||
      _time != _openedTime;

  /// Offers [day], in its place among the others. A day already offered,
  /// or one past [limits]' most, changes nothing.
  void addDay(CalendarDay day, PollLimits limits) {
    if (_days.contains(day) || !canAddDay(limits)) return;
    _days
      ..add(day)
      ..sort();
    notifyListeners();
  }

  void removeDay(CalendarDay day) {
    if (_days.remove(day)) notifyListeners();
  }

  void pickTime(ClockTime picked) {
    if (picked == _time) return;
    _time = picked;
    notifyListeners();
  }

  /// Takes the time away, so the days have none.
  void clearTime() {
    if (_time == null) return;
    _time = null;
    notifyListeners();
  }

  /// Sends the poll through the repository, giving up after
  /// `LoadingTiming.giveUpAfter`. A second press while it runs sends
  /// nothing, and nothing typed is lost either way.
  Future<EventSaveOutcome> send(PollLimits limits) async {
    if (_saving || !canSend(limits)) return const EventSaveSkipped();
    final sending = draft;
    _saving = true;
    notifyListeners();
    try {
      final made = await _send(sending).timeout(LoadingTiming.giveUpAfter);
      return EventSaved(made);
    } on EventsFailure catch (failure) {
      return EventNotSaved(failure.problem);
    } on TimeoutException {
      return const EventNotSaved(EventsProblem.unreachable);
    } finally {
      _saving = false;
      // The screen may have closed while the send ran.
      if (!_disposed) notifyListeners();
    }
  }

  Future<String> _send(PollDraft sending) async {
    // A poll can't be sent without its zone (the server refuses one with
    // none): a phone that can't name it can't get the poll through.
    final groupId = _groupId();
    if (groupId == null) throw const EventsFailure(EventsProblem.notAMember);
    final zoneName = await _zoneName();
    if (zoneName == null) {
      throw const EventsFailure(EventsProblem.unreachable);
    }
    Future<String> create() => _polls.createPoll(
      sending,
      groupId: groupId,
      zoneName: zoneName,
      eventId: _newEventId,
    );
    try {
      return await create();
    } on EventsFailure catch (failure) {
      if (failure.problem != EventsProblem.idTaken) rethrow;
      // Only another phone drawing the same random id: once more with a
      // fresh one, unseen; the new id is kept for a Retry.
      _newEventId = _ids.newId();
      return await create();
    }
  }

  static String? _shown(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  void dispose() {
    _disposed = true;
    title.dispose();
    note.dispose();
    placeName.dispose();
    address.dispose();
    super.dispose();
  }
}
