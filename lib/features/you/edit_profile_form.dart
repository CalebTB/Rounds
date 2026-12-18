import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/clock/clock.dart';
import '../../core/photos/profile_photo_store.dart';
import '../../core/theme/theme.dart';
import '../money/money_repository.dart';
import '../pay_links/pay_links_form.dart';
import '../profile/profile_form.dart';
import 'you_profile.dart';
import 'you_providers.dart';
import 'you_repository.dart';

/// How a press of Save ended.
enum EditOutcome {
  /// Everything changed is saved.
  saved,

  /// Something is wrong; the fields say what.
  invalid,

  /// The server refused the first name; the name field says so.
  nameRefused,

  /// A part didn't get through. Everything typed and picked is still
  /// there, and Retry saves again.
  unreachable,

  /// A save is already running.
  busy,
}

/// Edit profile's form (MvpYouEdit): your photo, first name and birthday
/// (setup's [profile] form, filled with yours), the birthday reminders
/// switch and your pay links ([payLinks]), and Save.
///
/// Save can be pressed once something differs from [start] and every field
/// is right. It sends only what changed: a new photo to the photo store
/// first, then the profile row, the pay links, and last the photo's path,
/// after which the old photo is deleted. A photo already sent isn't sent
/// again on Retry.
class EditProfileForm extends ChangeNotifier {
  EditProfileForm({
    required this.personId,
    required this.start,
    required YouRepository you,
    required MoneyRepository money,
    required ProfilePhotoStore Function() photos,
    required int? Function() nameLimit,
    required Clock clock,
  }) : _you = you,
       _money = money,
       _photos = photos,
       _reminders = start.birthdayReminders,
       profile = ProfileForm(
         personId: () => personId,
         nameLimit: nameLimit,
         clock: clock,
       ) {
    final saved = start.profile;
    profile.fill(
      name: saved.firstName,
      month: saved.birthMonth,
      day: saved.birthDay,
      year: start.birthYear,
    );
    final links = start.payLinks;
    payLinks.venmo.text = links.venmoShown ?? '';
    payLinks.cashApp.text = links.cashAppShown ?? '';
    payLinks.zelle.text = links.zelle ?? '';
    for (final field in _fields) {
      field.addListener(notifyListeners);
    }
    profile.addListener(notifyListeners);
  }

  final String personId;

  /// What the form opened with.
  final EditProfileStart start;
  final YouRepository _you;
  final MoneyRepository _money;

  /// Read only when a photo is saved or replaced.
  final ProfilePhotoStore Function() _photos;

  final ProfileForm profile;
  final payLinks = PayLinksForm();

  bool _reminders;
  Uint8List? _newPhoto;
  bool _photoRemoved = false;
  String? _sentPath;
  bool _saving = false;
  bool _disposed = false;

  List<Listenable> get _fields => [
    profile.name,
    profile.day,
    profile.year,
    payLinks.venmo,
    payLinks.cashApp,
    payLinks.zelle,
  ];

  bool get birthdayReminders => _reminders;
  bool get saving => _saving;

  /// The photo just picked, until it is saved.
  Uint8List? get newPhoto => _newPhoto;

  /// Whether Remove photo was picked, until it is saved.
  bool get photoRemoved => _photoRemoved;

  /// Whether the avatar shows a photo: a new one, or the saved one.
  bool get hasPhoto =>
      _newPhoto != null || (!_photoRemoved && start.profile.photoPath != null);

  void setBirthdayReminders(bool on) {
    _reminders = on;
    notifyListeners();
  }

  void pickPhoto(Uint8List jpeg) {
    _newPhoto = jpeg;
    _sentPath = null;
    _photoRemoved = false;
    notifyListeners();
  }

  void removePhoto() {
    _newPhoto = null;
    _sentPath = null;
    _photoRemoved = start.profile.photoPath != null;
    notifyListeners();
  }

  bool get _profileChanged {
    final saved = start.profile;
    return profile.name.text.trim() != saved.firstName ||
        profile.month != saved.birthMonth ||
        profile.day.text != (saved.birthDay?.toString() ?? '') ||
        profile.year.text != (start.birthYear?.toString() ?? '') ||
        _reminders != start.birthdayReminders;
  }

  bool get _linksChanged => payLinks.links != start.payLinks;

  bool get _photoChanged => _newPhoto != null || _photoRemoved;

  /// Whether anything differs from what the form opened with.
  bool get changed => _profileChanged || _linksChanged || _photoChanged;

  /// Whether Save can be pressed.
  bool get canSave => changed && profile.isValid && !_saving;

  /// Saves what changed, giving up on each part after
  /// `LoadingTiming.giveUpAfter`.
  Future<EditOutcome> save() async {
    if (_saving) return EditOutcome.busy;
    final draft = profile.check();
    if (draft == null) return EditOutcome.invalid;
    _saving = true;
    notifyListeners();
    try {
      final oldPath = start.profile.photoPath;
      final photo = _newPhoto;
      final newPath = photo != null
          ? _sentPath ??= await _photos()
                .upload(personId, photo)
                .timeout(LoadingTiming.giveUpAfter)
          : _photoRemoved
          ? null
          : oldPath;
      if (_profileChanged) {
        await _you
            .save(
              personId,
              YouChanges(
                firstName: draft.firstName,
                birthMonth: draft.birthMonth,
                birthDay: draft.birthDay,
                birthYear: draft.birthYear,
                birthdayReminders: _reminders,
              ),
            )
            .timeout(LoadingTiming.giveUpAfter);
      }
      if (_linksChanged && !await payLinks.save(_money)) {
        return EditOutcome.unreachable;
      }
      if (newPath != oldPath) {
        await _you.setPhoto(newPath).timeout(LoadingTiming.giveUpAfter);
        if (oldPath != null) await _photos().delete(oldPath);
      }
      return EditOutcome.saved;
    } on YouFailure catch (failure) {
      if (failure.problem != YouProblem.refused) return EditOutcome.unreachable;
      profile.nameRefused();
      return EditOutcome.nameRefused;
    } on ProfilePhotoFailure {
      return EditOutcome.unreachable;
    } on TimeoutException {
      return EditOutcome.unreachable;
    } finally {
      _saving = false;
      // The screen may have closed while the save ran.
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    profile.dispose();
    payLinks.dispose();
    super.dispose();
  }
}
