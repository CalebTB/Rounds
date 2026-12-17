import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show TextEditingController;

import '../../core/clock/clock.dart';
import '../../core/theme/theme.dart';
import 'profile_checks.dart';
import 'profile_draft.dart';
import 'profile_repository.dart';

/// How a press of Continue ended.
enum ContinueOutcome {
  /// Nobody is signed in any more, so there is no one to save for.
  incomplete,

  /// The profile is saved: Pay links is next.
  saved,

  /// The server refused the first name; the name field says so.
  nameRefused,

  /// The save didn't get through. Everything typed is still there.
  unreachable,

  /// A save is already running.
  busy,
}

/// Your profile's form: what is typed and picked, what is wrong with it,
/// and the save.
///
/// A field is checked when it loses focus, once something is typed in it,
/// and every field is checked when Continue is pressed, never on each key
/// (TextField README). A change or a pick only clears: an error stays
/// while its problem is still there, and goes the moment it is fixed. A
/// new problem waits for leaving the field or Continue, so the line never
/// says something that is no longer true and never shakes on a key.
///
/// A name the server refused stays refused until its text changes, since
/// only the server can tell.
class ProfileForm extends ChangeNotifier {
  /// With no [profiles] the form only checks, as Edit profile's does, and
  /// [save] has nothing to save through.
  ProfileForm({
    ProfileRepository? profiles,
    required String? Function() personId,
    required int? Function() nameLimit,
    required Clock clock,
  }) : _profiles = profiles,
       _personId = personId,
       _nameLimit = nameLimit,
       _clock = clock;

  final ProfileRepository? _profiles;
  final String? Function() _personId;
  final int? Function() _nameLimit;
  final Clock _clock;

  final name = TextEditingController();
  final day = TextEditingController();
  final year = TextEditingController();

  int? _month;
  NameProblem? _nameProblem;
  BirthdayProblem? _monthProblem;
  BirthdayProblem? _dayProblem;
  BirthdayProblem? _yearProblem;
  int _nameTries = 0;
  int _birthdayTries = 0;
  bool _saving = false;
  bool _disposed = false;

  /// What the name row shows besides the name: its problem and its tries.
  final _nameShown = ValueNotifier<(NameProblem?, int)>((null, 0));

  /// Tells only when the name's problem or tries change, so a pick of the
  /// birthday doesn't redraw the name row.
  Listenable get nameChanges => _nameShown;

  /// 1 to 12, or null until one is picked.
  int? get month => _month;
  NameProblem? get nameProblem => _nameProblem;

  /// The birthday's one line: its first problem, month, then day, then
  /// year.
  BirthdayProblem? get birthdayProblem =>
      _monthProblem ?? _dayProblem ?? _yearProblem;

  /// Whether any of the birthday's problems is about the month, the day
  /// or the year: those fields get the `danger` ring.
  bool get monthMarked => _marked((problem) => problem.marksMonth);
  bool get dayMarked => _marked((problem) => problem.marksDay);
  bool get yearMarked => _marked((problem) => problem.marksYear);

  bool _marked(bool Function(BirthdayProblem) marks) => [
    _monthProblem,
    _dayProblem,
    _yearProblem,
  ].any((problem) => problem != null && marks(problem));

  /// Raised on each Continue that finds the name, or the birthday, wrong,
  /// so it shakes again (Motion 15).
  int get nameTries => _nameTries;
  int get birthdayTries => _birthdayTries;
  bool get saving => _saving;

  /// The longest first name, or null while it isn't known.
  int? get nameLimit => _nameLimit();

  /// The latest birth year: this year on the phone's clock.
  int get latestYear => _clock.now().year;

  /// The year as typed, when it is a plausible one.
  int? get typedYear => plausibleYear(year.text, latest: latestYear);

  void nameChanged() {
    final was = _nameProblem;
    if (was == null) return;
    // What the server refused can't be checked here: a change clears it.
    if (was == NameProblem.refused || _checkName() != was) {
      _nameProblem = null;
      notifyListeners();
    }
  }

  void nameLeft() {
    if (_nameProblem == NameProblem.refused) return;
    if (name.text.trim().isEmpty && _nameProblem == null) return;
    _nameProblem = _checkName();
    notifyListeners();
  }

  void pickMonth(int picked) {
    _month = picked;
    _clearFixedBirthday();
    notifyListeners();
  }

  /// iPhone: the date wheel sets the month, the day and the year at once,
  /// as it turns (decision 31). A pick only clears, as [pickMonth] does.
  void pickBirthday({required int month, required int day, int? year}) {
    _month = month;
    this.day.text = '$day';
    this.year.text = year == null ? '' : '$year';
    _clearFixedBirthday();
    notifyListeners();
  }

  /// The day as a number, when one is filled in.
  int? get dayNumber => int.tryParse(day.text);

  void dayChanged() => _birthdayChanged();

  void dayLeft() {
    if (day.text.isEmpty && _dayProblem == null) return;
    _dayProblem = _checkDay();
    notifyListeners();
  }

  void yearChanged() => _birthdayChanged();

  void yearLeft() {
    _yearProblem = _checkYear();
    if (day.text.isNotEmpty || _dayProblem != null) _dayProblem = _checkDay();
    notifyListeners();
  }

  /// A typed change to the day or the year. While the birthday shows a
  /// problem it redraws, so its line can name what is typed now.
  void _birthdayChanged() {
    if (birthdayProblem == null) return;
    _clearFixedBirthday();
    notifyListeners();
  }

  /// Clears each birthday problem that is fixed, and nothing more: no new
  /// problem comes from a change.
  void _clearFixedBirthday() {
    if (checkMonth(_month) != _monthProblem) _monthProblem = null;
    if (_checkDay() != _dayProblem) _dayProblem = null;
    if (_checkYear() != _yearProblem) _yearProblem = null;
  }

  /// Fills the form with a profile already saved, as Edit profile opens
  /// with yours. Nothing is marked wrong. A profile with no birthday yet
  /// (Sprint 18) leaves the birthday empty.
  void fill({
    required String name,
    required int? month,
    required int? day,
    int? year,
  }) {
    this.name.text = name;
    if (month == null || day == null) return notifyListeners();
    pickBirthday(month: month, day: day, year: year);
  }

  /// Whether every field is right as it stands, checked quietly: nothing
  /// is marked and nothing shakes. A name the server refused stays wrong
  /// until it changes.
  bool get isValid =>
      _nameProblem != NameProblem.refused &&
      _checkName() == null &&
      checkMonth(_month) == null &&
      _checkDay() == null &&
      _checkYear() == null;

  /// The server refused the first name: the name field says so, and it
  /// shakes, until its text changes.
  void nameRefused() {
    _nameProblem = NameProblem.refused;
    _nameTries++;
    notifyListeners();
  }

  /// Continue's check of every field. Returns what to save, or null when
  /// something is wrong, with each wrong field marked and shaking again.
  ProfileDraft? check() {
    if (_nameProblem != NameProblem.refused) _nameProblem = _checkName();
    _monthProblem = checkMonth(_month);
    _yearProblem = _checkYear();
    _dayProblem = _checkDay();
    if (_nameProblem != null) _nameTries++;
    if (birthdayProblem != null) _birthdayTries++;
    notifyListeners();
    final month = _month;
    if (_nameProblem != null || birthdayProblem != null || month == null) {
      return null;
    }
    return ProfileDraft(
      firstName: name.text,
      birthMonth: month,
      birthDay: int.parse(day.text),
      birthYear: typedYear,
    );
  }

  /// Saves [draft], from [check], through the repository, giving up after
  /// `LoadingTiming.giveUpAfter`. Nothing typed is lost either way.
  Future<ContinueOutcome> save(ProfileDraft draft) async {
    final personId = _personId();
    final profiles = _profiles;
    if (_saving) return ContinueOutcome.busy;
    if (personId == null || profiles == null) {
      return ContinueOutcome.incomplete;
    }
    _saving = true;
    notifyListeners();
    try {
      await profiles
          .saveProfile(personId, draft)
          .timeout(LoadingTiming.giveUpAfter);
      return ContinueOutcome.saved;
    } on ProfileSaveFailure catch (failure) {
      if (failure.problem != ProfileSaveProblem.refused) {
        return ContinueOutcome.unreachable;
      }
      _nameProblem = NameProblem.refused;
      _nameTries++;
      return ContinueOutcome.nameRefused;
    } on TimeoutException {
      return ContinueOutcome.unreachable;
    } finally {
      _saving = false;
      // The screen may have closed while the save ran.
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    _nameShown.value = (_nameProblem, _nameTries);
    super.notifyListeners();
  }

  NameProblem? _checkName() => checkFirstName(name.text, max: nameLimit);

  BirthdayProblem? _checkDay() =>
      checkDay(day.text, month: _month, year: typedYear);

  BirthdayProblem? _checkYear() => checkYear(year.text, latest: latestYear);

  @override
  void dispose() {
    _disposed = true;
    _nameShown.dispose();
    name.dispose();
    day.dispose();
    year.dispose();
    super.dispose();
  }
}
