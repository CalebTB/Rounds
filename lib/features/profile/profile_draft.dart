import 'package:flutter/foundation.dart';

/// What Your profile saves: first name and birthday, the year optional
/// (decision 10: only Sprint 1's columns).
///
/// The first name is trimmed here, because the server refuses a name with
/// a space at either end rather than trimming it.
@immutable
class ProfileDraft {
  ProfileDraft({
    required String firstName,
    required this.birthMonth,
    required this.birthDay,
    this.birthYear,
  }) : firstName = firstName.trim();

  final String firstName;

  /// 1 to 12.
  final int birthMonth;

  /// 1 to the last day of [birthMonth]; February 29 is allowed, and with a
  /// year it needs a leap year.
  final int birthDay;

  /// Optional, 1900 to this year. Never shown to anyone, and never read
  /// back from the server.
  final int? birthYear;

  @override
  bool operator ==(Object other) =>
      other is ProfileDraft &&
      other.firstName == firstName &&
      other.birthMonth == birthMonth &&
      other.birthDay == birthDay &&
      other.birthYear == birthYear;

  @override
  int get hashCode => Object.hash(firstName, birthMonth, birthDay, birthYear);

  @override
  String toString() =>
      'ProfileDraft($firstName, $birthMonth/$birthDay, $birthYear)';
}
