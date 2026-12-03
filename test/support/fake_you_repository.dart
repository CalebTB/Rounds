import 'package:rounds/features/you/you_profile.dart';
import 'package:rounds/features/you/you_repository.dart';

import 'fake_crew_repository.dart';

/// Your own profile in memory, for Your profile and Edit profile. Everyone
/// starts as the default crew has them (`fakePeople`), with no photo, no
/// year and birthday reminders on; [put], [years] and [reminders] change
/// that. [caller] is who is signed in.
///
/// It keeps every [saved] change and [photoPaths] set, in order. With
/// [failure] set, every call throws it; with [saveFailure], only [save].
class FakeYouRepository implements YouRepository {
  FakeYouRepository({required this.caller}) {
    for (final MapEntry(key: id, value: person) in fakePeople.entries) {
      _profiles[id] = YouProfile(
        firstName: person.firstName,
        birthMonth: person.birthMonth,
        birthDay: person.birthDay,
      );
    }
  }

  final String? Function() caller;
  final _profiles = <String, YouProfile>{};

  /// Birth years by person; absent for none.
  final years = <String, int>{};

  /// The birthday reminders switch by person; absent for on.
  final reminders = <String, bool>{};

  final saved = <({String personId, YouChanges changes})>[];
  final photoPaths = <String?>[];

  YouFailure? failure;
  YouFailure? saveFailure;

  void put(String personId, YouProfile profile) =>
      _profiles[personId] = profile;

  /// [personId]'s profile as the server has it now.
  YouProfile? profileOf(String personId) => _profiles[personId];

  String get _me {
    final me = caller();
    if (me == null) throw const YouFailure(YouProblem.unreachable);
    return me;
  }

  void _check() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<YouProfile> profile(String personId) async {
    _check();
    final found = _profiles[personId];
    if (found == null) throw const YouFailure(YouProblem.unreachable);
    return found;
  }

  @override
  Future<int?> birthYear() async {
    _check();
    return years[_me];
  }

  @override
  Future<bool> birthdayRemindersOn() async {
    _check();
    return reminders[_me] ?? true;
  }

  @override
  Future<void> save(String personId, YouChanges changes) async {
    _check();
    final error = saveFailure;
    if (error != null) throw error;
    saved.add((personId: personId, changes: changes));
    final was = _profiles[personId];
    _profiles[personId] = YouProfile(
      firstName: changes.firstName,
      birthMonth: changes.birthMonth,
      birthDay: changes.birthDay,
      photoPath: was?.photoPath,
    );
    final year = changes.birthYear;
    if (year == null) {
      years.remove(personId);
    } else {
      years[personId] = year;
    }
    reminders[personId] = changes.birthdayReminders;
  }

  @override
  Future<void> setPhoto(String? path) async {
    _check();
    final me = _me;
    photoPaths.add(path);
    final was = _profiles[me];
    if (was == null) return;
    _profiles[me] = YouProfile(
      firstName: was.firstName,
      birthMonth: was.birthMonth,
      birthDay: was.birthDay,
      photoPath: path,
    );
  }
}
