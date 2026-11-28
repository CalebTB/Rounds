import 'package:flutter/foundation.dart';

/// The longest first name and group name the server takes, from
/// `app_config` (`display_name_max_length` and `group_name_max_length`).
///
/// Counted as the server counts them: in code points, so an emoji made of
/// several counts as several. A field's maximum length and the too-long
/// error's number both come from here; the app writes no number of its own.
@immutable
class NameLimits {
  const NameLimits({required this.firstName, required this.groupName});

  final int firstName;
  final int groupName;

  @override
  bool operator ==(Object other) =>
      other is NameLimits &&
      other.firstName == firstName &&
      other.groupName == groupName;

  @override
  int get hashCode => Object.hash(firstName, groupName);

  @override
  String toString() => 'NameLimits($firstName, $groupName)';
}
