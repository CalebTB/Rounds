import 'package:flutter/foundation.dart';

/// Your own profile as Your profile and Edit profile read it: your first
/// name, your birthday's month and day, and your photo's path. Never the
/// year: nobody can read `birth_year` (`YouRepository.birthYear` asks for
/// your own).
@immutable
class YouProfile {
  const YouProfile({
    required this.firstName,
    required this.birthMonth,
    required this.birthDay,
    this.photoPath,
  });

  final String firstName;

  /// 1 to 12, or null with [birthDay] while the profile has no birthday:
  /// one made on the website (Sprint 18), until Your profile asks for it.
  final int? birthMonth;
  final int? birthDay;

  /// Where your photo is in Storage, or null for none.
  final String? photoPath;

  @override
  bool operator ==(Object other) =>
      other is YouProfile &&
      other.firstName == firstName &&
      other.birthMonth == birthMonth &&
      other.birthDay == birthDay &&
      other.photoPath == photoPath;

  @override
  int get hashCode => Object.hash(firstName, birthMonth, birthDay, photoPath);

  @override
  String toString() =>
      'YouProfile($firstName, $birthMonth/$birthDay, $photoPath)';
}

/// What Edit profile's Save writes to your profile row: the first name,
/// trimmed, the birthday with its optional year, and whether your group
/// hears about your birthday a week before (decision 5).
@immutable
class YouChanges {
  YouChanges({
    required String firstName,
    required this.birthMonth,
    required this.birthDay,
    required this.birthYear,
    required this.birthdayReminders,
  }) : firstName = firstName.trim();

  final String firstName;
  final int birthMonth;
  final int birthDay;

  /// Null takes the year off.
  final int? birthYear;
  final bool birthdayReminders;

  @override
  bool operator ==(Object other) =>
      other is YouChanges &&
      other.firstName == firstName &&
      other.birthMonth == birthMonth &&
      other.birthDay == birthDay &&
      other.birthYear == birthYear &&
      other.birthdayReminders == birthdayReminders;

  @override
  int get hashCode => Object.hash(
    firstName,
    birthMonth,
    birthDay,
    birthYear,
    birthdayReminders,
  );

  @override
  String toString() =>
      'YouChanges($firstName, $birthMonth/$birthDay, $birthYear, '
      'reminders: $birthdayReminders)';
}
