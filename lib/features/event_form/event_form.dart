import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show TextEditingController;

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/ids/id_maker.dart';
import '../../core/theme/theme.dart';
import '../events/event_copy.dart';
import '../events/event_draft.dart';
import '../events/event_repeat.dart';
import '../events/events_failure.dart';
import '../events/events_repository.dart';
import 'whos_it_for.dart';

/// Makes a new event from the form in place of `create_event`, with the
/// same fields, returning its id, and failing with an `EventsFailure` as
/// `EventsRepository.create` does: Make it an event's `headcount_to_event`
/// (Chat piece 2).
typedef EventMaker =
    Future<String> Function(
      EventDraft draft, {
      required PhoneTimeZone zone,
      String? zoneName,
      required String eventId,
      String? circleId,
      required bool guestsOn,
    });

/// What the form saves: a new event in a group, or changes to one.
sealed class EventFormTarget {
  const EventFormTarget();
}

/// Create event: a new event in the group with [groupId], or in none when
/// the person isn't in one, which can't send.
final class NewEventIn extends EventFormTarget {
  const NewEventIn(this.groupId);

  final String? groupId;
}

/// Edit event: new values for the event with [eventId].
final class ChangesTo extends EventFormTarget {
  const ChangesTo(this.eventId);

  final String eventId;
}

/// How a press of Send or Save changes ended.
sealed class EventSaveOutcome {
  const EventSaveOutcome();
}

/// Saved: the event's id, the new one's for Create.
final class EventSaved extends EventSaveOutcome {
  const EventSaved(this.eventId);

  final String eventId;
}

/// Not saved, for [problem]. Everything typed is still there.
final class EventNotSaved extends EventSaveOutcome {
  const EventNotSaved(this.problem);

  final EventsProblem problem;
}

/// Nothing was sent: a save is already running, or the form can't be
/// saved yet.
final class EventSaveSkipped extends EventSaveOutcome {
  const EventSaveSkipped();
}

/// Create event's and Edit event's form: the name, the day, the time, how
/// often it repeats, the cost per person (money-1), where, the note and
/// the Secret Santa switch, and the save.
///
/// It needs a name and a day to send ([complete]); nothing else is
/// checked here, since the fields stop at their limits as they are typed
/// in and the button can't be pressed until it is complete. Edit opens on
/// the event's values ([from]) and can be saved once one of them has
/// [changed]. Do it again opens Create on a past event's name, place,
/// address and note ([copyOf]), with no day or time yet.
///
/// Create also says who the event is for (Sprint 16.5): the group, or one
/// of the person's circles in it ([circleId]), which New event for a
/// circle opens on; and, from Sprint 17, the group plus guests or just a
/// guest list ([whoFor]), which makes a one-off with no group.
class EventForm extends ChangeNotifier {
  EventForm({
    required EventFormTarget target,
    required EventsRepository events,
    required PhoneTimeZone Function() zone,
    required Future<String?> Function() zoneName,
    required IdMaker ids,
    EventDraft? from,
    EventCopy? copyOf,
    String? circleId,
    CalendarDay? day,
    ClockTime? time,
    EventMaker? maker,
  }) : assert(from == null || copyOf == null, 'Edit or Do it again'),
       assert(day == null || from == null, 'Edit keeps its day'),
       assert(time == null || from == null, 'Edit keeps its time'),
       assert(circleId == null || from == null, 'Edit keeps its audience'),
       _target = target,
       _events = events,
       _zone = zone,
       _zoneName = zoneName,
       _ids = ids,
       _from = from,
       _copyOf = copyOf,
       _circleId = circleId,
       _openedCircleId = circleId,
       _newEventId = target is NewEventIn ? ids.newId() : null,
       _day = from?.day ?? day,
       _openedDay = day,
       _maker = maker,
       _time = from?.time ?? time,
       _openedTime = time,
       _repeat = from?.repeat,
       _costPerHeadCents = from?.costPerHeadCents,
       _secretSanta = from?.secretSanta ?? false,
       _bringList = from?.bringList ?? false {
    title.text = from?.title ?? copyOf?.title ?? '';
    note.text = from?.note ?? copyOf?.note ?? '';
    placeName.text = from?.placeName ?? copyOf?.placeName ?? '';
    address.text = from?.address ?? copyOf?.address ?? '';
    for (final typed in [title, note, placeName, address]) {
      typed.addListener(notifyListeners);
    }
  }

  EventFormTarget _target;

  /// What it saves. Create's group may become known after the form opens:
  /// the screen passes it on here, and the next Send goes to it. Create
  /// stays Create and Edit stays Edit.
  EventFormTarget get target => _target;
  set target(EventFormTarget next) {
    assert(
      next.runtimeType == _target.runtimeType,
      'A form is Create or Edit for good',
    );
    _target = next;
  }

  final EventsRepository _events;

  /// The phone's zone when the form saves: the day and time are as its
  /// clock reads them.
  final PhoneTimeZone Function() _zone;

  /// The phone's zone's name when the form saves, sent with the event so
  /// the server ends its day and repeats it in that zone.
  final Future<String?> Function() _zoneName;
  final IdMaker _ids;
  final EventDraft? _from;

  /// The past event Do it again copied, or null.
  final EventCopy? _copyOf;

  /// Create's id for the new event, picked once as the form opens and sent
  /// with every Send and Retry, so a send that seemed to fail and is sent
  /// again makes one event, not two (decision 23). Picked afresh only when
  /// the server says another event has it.
  String? _newEventId;

  final title = TextEditingController();
  final note = TextEditingController();
  final placeName = TextEditingController();
  final address = TextEditingController();

  CalendarDay? _day;
  ClockTime? _time;

  /// The day a new event opened on, from a headcount (Chat piece 2): not
  /// something typed or changed.
  final CalendarDay? _openedDay;

  /// The time a new event opened on, from a chat message (Chat piece 4):
  /// not something typed or changed either.
  final ClockTime? _openedTime;

  /// Makes the new event in place of `create_event`, as Make it an event
  /// does with `headcount_to_event` (Chat piece 2); null for the usual.
  final EventMaker? _maker;

  /// The circle it is for, or null for the whole group; and the one the
  /// form opened on, which Cancel doesn't ask about.
  String? _circleId;
  String? _openedCircleId;
  WhoFor _whoFor = WhoFor.group;
  EventRepeat? _repeat;
  int? _costPerHeadCents;
  bool _secretSanta;
  bool _bringList;
  Uint8List? _cover;
  bool _saving = false;
  bool _disposed = false;

  /// The circle the new event is for, or null for the whole group. Edit
  /// can't change who an event is for.
  String? get circleId => _circleId;

  /// Who it is for when it isn't for a circle: the group, the group plus
  /// guests, or just a guest list. Edit can't change it.
  WhoFor get whoFor => _circleId == null ? _whoFor : WhoFor.group;

  /// Whether Send makes a one-off: just a guest list, with no group.
  bool get makesOneOff => whoFor == WhoFor.guestList;

  /// The day, as the phone's calendar reads it, or null until one is
  /// picked.
  CalendarDay? get day => _day;

  /// The start time on the phone's clock, or null for a day only.
  ClockTime? get time => _time;

  /// How often it repeats, or null for Never.
  EventRepeat? get repeat => _repeat;

  /// The host's estimate per person in whole cents (money-1), or null for
  /// none.
  int? get costPerHeadCents => _costPerHeadCents;
  bool get secretSanta => _secretSanta;

  /// Whether the Bring list switch is on. Off on Edit only hides the list:
  /// the server keeps its things (Sprint 12, decision 5).
  bool get bringList => _bringList;

  /// The picture picked from the phone for the new event's cover
  /// (photos-2), kept here until the event is made and it can go up; null
  /// for none. A one-off has none. Edit's cover changes on its own, never
  /// through here.
  Uint8List? get cover => makesOneOff ? null : _cover;
  bool get saving => _saving;

  /// Whether it is Create event's form, not Edit's.
  bool get isNew => target is NewEventIn;

  /// The place's name and the address as they will be saved, trimmed, or
  /// null when left empty: what the Where field shows.
  String? get placeShown => _shown(placeName.text);
  String? get addressShown => _shown(address.text);

  /// Whether it has what it needs to send: a name and a day.
  bool get complete => title.text.trim().isNotEmpty && _day != null;

  /// What would be saved now, or null until it is [complete].
  EventDraft? get draft {
    final picked = _day;
    if (!complete || picked == null) return null;
    return EventDraft(
      title: title.text,
      day: picked,
      time: _time,
      repeat: _repeat,
      note: note.text,
      placeName: placeName.text,
      address: address.text,
      secretSanta: _secretSanta,
      bringList: _bringList,
      costPerHeadCents: _costPerHeadCents,
    );
  }

  /// Whether anything would save differently from what the form opened
  /// with. Always true for a new event.
  bool get changed => _from == null || draft != _from;

  /// Whether Send or Save changes can be pressed.
  bool get ready => complete && changed;

  /// Whether closing would throw something away, so Cancel asks first
  /// (decision 22): for Create, anything typed or picked, past what Do it
  /// again filled in; for Edit, any change.
  bool get hasEdits {
    if (!isNew) return changed;
    final copy = _copyOf;
    return [
          (title, copy?.title),
          (note, copy?.note),
          (placeName, copy?.placeName),
          (address, copy?.address),
        ].any((typed) => typed.$1.text.trim() != (typed.$2?.trim() ?? '')) ||
        _day != _openedDay ||
        _time != _openedTime ||
        _repeat != null ||
        _costPerHeadCents != null ||
        _secretSanta ||
        _bringList ||
        _cover != null ||
        _circleId != _openedCircleId ||
        whoFor != WhoFor.group;
  }

  /// Makes the new event for the circle with [id], or for the whole group
  /// when it is null.
  void pickCircle(String? id) {
    if (id == _circleId) return;
    _circleId = id;
    notifyListeners();
  }

  /// Makes the new event for what the Who's it for sheet closed with.
  void pickWho(WhoPicked picked) {
    final circleId = picked.circleId;
    if (circleId != null) return pickCircle(circleId);
    if (_circleId == null && picked.whoFor == _whoFor) return;
    _circleId = null;
    _whoFor = picked.whoFor;
    notifyListeners();
  }

  /// The circle picked is gone (deleted, or the person taken out of it):
  /// the event is for the whole group again, and nothing is left to ask
  /// about on Cancel for it.
  void dropCircle() {
    if (_circleId == null) return;
    _circleId = null;
    _openedCircleId = null;
    notifyListeners();
  }

  /// Makes [jpeg] the new event's cover.
  void pickCover(Uint8List jpeg) {
    assert(isNew, 'Edit changes the event\'s own cover');
    _cover = jpeg;
    notifyListeners();
  }

  void pickDay(CalendarDay picked) {
    if (picked == _day) return;
    _day = picked;
    notifyListeners();
  }

  void pickTime(ClockTime picked) {
    if (picked == _time) return;
    _time = picked;
    notifyListeners();
  }

  /// Takes the time away, so the event is a day only (decision 10).
  void clearTime() {
    if (_time == null) return;
    _time = null;
    notifyListeners();
  }

  /// Sets how often it repeats; null is Never.
  void pickRepeat(EventRepeat? picked) {
    if (picked == _repeat) return;
    _repeat = picked;
    notifyListeners();
  }

  /// Sets the cost per person in whole cents; null or 0 takes it away.
  void pickCostPerHead(int? cents) {
    final picked = cents == 0 ? null : cents;
    if (picked == _costPerHeadCents) return;
    _costPerHeadCents = picked;
    notifyListeners();
  }

  void switchBringList(bool on) {
    if (on == _bringList) return;
    _bringList = on;
    notifyListeners();
  }

  void switchSecretSanta(bool on) {
    if (on == _secretSanta) return;
    _secretSanta = on;
    notifyListeners();
  }

  /// Sends the event, or saves the changes, through the repository, giving
  /// up after `LoadingTiming.giveUpAfter`. A second press while it runs
  /// sends nothing. Nothing typed is lost either way.
  Future<EventSaveOutcome> save() async {
    final sending = draft;
    if (_saving || sending == null || !changed) {
      return const EventSaveSkipped();
    }
    _saving = true;
    notifyListeners();
    try {
      final saved = await _send(sending).timeout(LoadingTiming.giveUpAfter);
      return EventSaved(saved);
    } on EventsFailure catch (failure) {
      return EventNotSaved(failure.problem);
    } on TimeoutException {
      return const EventNotSaved(EventsProblem.unreachable);
    } finally {
      _saving = false;
      // The screen may have closed while the save ran.
      if (!_disposed) notifyListeners();
    }
  }

  Future<String> _send(EventDraft sending) async {
    final zone = _zone();
    final zoneName = await _zoneName();
    switch (_target) {
      case NewEventIn(:final groupId):
        final oneOff = makesOneOff;
        if (groupId == null && !oneOff) {
          throw const EventsFailure(EventsProblem.notAMember);
        }
        final maker = _maker;
        Future<String> create() => maker != null
            ? maker(
                sending,
                zone: zone,
                zoneName: zoneName,
                eventId: _newEventId!,
                circleId: _circleId,
                guestsOn: whoFor != WhoFor.group,
              )
            : _events.create(
                oneOff ? null : groupId,
                sending,
                zone: zone,
                zoneName: zoneName,
                eventId: _newEventId!,
                circleId: _circleId,
                guestsOn: whoFor != WhoFor.group,
              );
        try {
          return await create();
        } on EventsFailure catch (failure) {
          if (failure.problem != EventsProblem.idTaken) rethrow;
          // Only another phone drawing the same random id: that event was
          // never this person's. Once, with a fresh id, unseen; the new id
          // is kept for a Retry.
          _newEventId = _ids.newId();
          return await create();
        }
      case ChangesTo(:final eventId):
        await _events.update(eventId, sending, zone: zone, zoneName: zoneName);
        return eventId;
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
