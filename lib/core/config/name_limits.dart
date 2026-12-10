import 'package:flutter/foundation.dart';

/// The longest first name, group name and circle name the server takes,
/// from `app_config` (`display_name_max_length`, `group_name_max_length`
/// and `circle_name_max_length`).
///
/// Counted as the server counts them: in code points, so an emoji made of
/// several counts as several. A field's maximum length and the too-long
/// error's number both come from here; the app writes no number of its own.
@immutable
class NameLimits {
  const NameLimits({
    required this.firstName,
    required this.groupName,
    required this.circleName,
  });

  final int firstName;
  final int groupName;
  final int circleName;

  @override
  bool operator ==(Object other) =>
      other is NameLimits &&
      other.firstName == firstName &&
      other.groupName == groupName &&
      other.circleName == circleName;

  @override
  int get hashCode => Object.hash(firstName, groupName, circleName);

  @override
  String toString() => 'NameLimits($firstName, $groupName, $circleName)';
}
