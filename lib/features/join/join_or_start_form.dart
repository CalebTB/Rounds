import 'package:flutter/foundation.dart';

import 'join_try.dart';

/// The two fields on Join or start a group.
enum JoinField { code, groupName }

/// Why a typed code didn't get the person in, said under the code field.
enum CodeProblem {
  /// No invite has that code: the board's mistyped-code line.
  notFound,

  /// The code's invite expired or was replaced (RD005).
  expired,

  /// The person is already in a group (RD003).
  alreadyInGroup,

  /// The person's profile isn't saved yet (RD002).
  noProfile,

  /// Too many wrong codes in the last hour (RD014). No board draws it, so
  /// it is said as the others are.
  tooManyTries,
}

/// Why a typed group name didn't start a group, said under its field.
enum GroupNameProblem {
  /// Longer than `app_config`'s group name limit.
  tooLong,

  /// The server refused the name for another reason (23514).
  refused,

  /// The person is already in a group (RD003).
  alreadyInGroup,

  /// The person's profile isn't saved yet (RD002).
  noProfile,
}

/// What is typed on Join or start a group, what the main button does with
/// it, the try under way, and what went wrong with the last one.
@immutable
class JoinOrStartForm {
  const JoinOrStartForm()
    : this._(
        code: '',
        groupName: '',
        lastEdited: null,
        working: null,
        codeProblem: null,
        codeTries: 0,
        groupNameProblem: null,
        groupNameTries: 0,
      );

  const JoinOrStartForm._({
    required this.code,
    required this.groupName,
    required this.lastEdited,
    required this.working,
    required this.codeProblem,
    required this.codeTries,
    required this.groupNameProblem,
    required this.groupNameTries,
  });

  /// The code field, as typed.
  final String code;

  /// The group name field, as typed.
  final String groupName;

  /// The field typed in most recently: it wins when both have text.
  final JoinField? lastEdited;

  /// The join or start waiting on the server, or null.
  final JoinTry? working;

  final CodeProblem? codeProblem;

  /// How many tries the code field has failed, so each one shakes it.
  final int codeTries;

  final GroupNameProblem? groupNameProblem;

  /// How many tries the group name field has failed.
  final int groupNameTries;

  /// Spaces and hyphens don't count: the server ignores them in a code.
  static final RegExp _ignoredInCode = RegExp(r'[\s-]');

  /// Whether a code is typed.
  bool get hasCode => code.replaceAll(_ignoredInCode, '').isNotEmpty;

  /// Whether a group name is typed. Spaces alone are not a name.
  bool get hasGroupName => groupName.trim().isNotEmpty;

  /// Whether [field] has text in it.
  bool has(JoinField field) => switch (field) {
    JoinField.code => hasCode,
    JoinField.groupName => hasGroupName,
  };

  /// What the main button would do now: join with the code or start with
  /// the name, whichever field has text, and the one edited last when both
  /// do. Null with nothing typed.
  JoinTry? get next {
    final join = JoinTry.join(code);
    final start = JoinTry.start(groupName.trim());
    if (hasCode && hasGroupName) {
      return lastEdited == JoinField.code ? join : start;
    }
    if (hasCode) return join;
    if (hasGroupName) return start;
    return null;
  }

  /// Whether the field [attempt] came from still holds what it sent. Once
  /// that field is edited, what the server said about the try is no longer
  /// about what is typed.
  bool stillHolds(JoinTry attempt) => attempt.starts
      ? groupName.trim() == attempt.groupName
      : code == attempt.code;

  /// A new [code]: any problem with the last one clears.
  JoinOrStartForm withCode(String code) => _copy(
    code: code,
    lastEdited: JoinField.code,
    working: working,
    codeProblem: null,
    groupNameProblem: groupNameProblem,
  );

  /// A new [groupName]: any problem with the last one clears.
  JoinOrStartForm withGroupName(String groupName) => _copy(
    groupName: groupName,
    lastEdited: JoinField.groupName,
    working: working,
    codeProblem: codeProblem,
    groupNameProblem: null,
  );

  /// The same text, with [field] counting as the one edited last.
  JoinOrStartForm editedLast(JoinField field) => _copy(
    lastEdited: field,
    working: working,
    codeProblem: codeProblem,
    groupNameProblem: groupNameProblem,
  );

  /// [attempt] is waiting on the server.
  JoinOrStartForm workingOn(JoinTry attempt) => _copy(
    working: attempt,
    codeProblem: codeProblem,
    groupNameProblem: groupNameProblem,
  );

  /// The try ended without an answer to show in a field.
  JoinOrStartForm idle() => _copy(
    working: null,
    codeProblem: codeProblem,
    groupNameProblem: groupNameProblem,
  );

  /// The try ended: the code didn't work, for [problem].
  JoinOrStartForm codeRefused(CodeProblem problem) => _copy(
    working: null,
    codeProblem: problem,
    codeTries: codeTries + 1,
    groupNameProblem: groupNameProblem,
  );

  /// The try ended: the group name didn't work, for [problem].
  JoinOrStartForm groupNameRefused(GroupNameProblem problem) => _copy(
    working: null,
    codeProblem: codeProblem,
    groupNameProblem: problem,
    groupNameTries: groupNameTries + 1,
  );

  /// What can be null is always passed, since null clears it.
  JoinOrStartForm _copy({
    String? code,
    String? groupName,
    JoinField? lastEdited,
    required JoinTry? working,
    required CodeProblem? codeProblem,
    int? codeTries,
    required GroupNameProblem? groupNameProblem,
    int? groupNameTries,
  }) => JoinOrStartForm._(
    code: code ?? this.code,
    groupName: groupName ?? this.groupName,
    lastEdited: lastEdited ?? this.lastEdited,
    working: working,
    codeProblem: codeProblem,
    codeTries: codeTries ?? this.codeTries,
    groupNameProblem: groupNameProblem,
    groupNameTries: groupNameTries ?? this.groupNameTries,
  );
}
