import 'package:flutter/foundation.dart';

/// One go at getting into a group: joining with a typed code, or starting
/// a group with a typed name. The main button names the one it would make.
@immutable
class JoinTry {
  /// Join the group whose invite has [code], as typed: the server reads it
  /// in any case, with spaces and hyphens ignored.
  const JoinTry.join(String this.code) : groupName = null;

  /// Start a group called [groupName], already trimmed.
  const JoinTry.start(String this.groupName) : code = null;

  final String? code;
  final String? groupName;

  /// True for a start, false for a join.
  bool get starts => groupName != null;

  @override
  bool operator ==(Object other) =>
      other is JoinTry && other.code == code && other.groupName == groupName;

  @override
  int get hashCode => Object.hash(code, groupName);

  @override
  String toString() =>
      starts ? 'JoinTry.start($groupName)' : 'JoinTry.join($code)';
}
