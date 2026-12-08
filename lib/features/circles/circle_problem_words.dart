import '../../l10n/generated/app_localizations.dart';
import 'circle_failure.dart';

/// What a problem toast says when making, changing or deleting a circle
/// didn't work. [deleting] for a delete, whose out-of-reach line says it
/// wasn't deleted rather than saved.
String circleProblemWords(
  AppLocalizations strings,
  CircleProblem problem, {
  bool deleting = false,
}) => switch (problem) {
  CircleProblem.notAMember => strings.circleProblemNotAMember,
  CircleProblem.circleNotFound => strings.circleProblemNotFound,
  CircleProblem.needsPeople => strings.circleProblemNeedsPeople,
  CircleProblem.notCreator => strings.circleProblemNotCreator,
  CircleProblem.memberGone => strings.circleProblemMemberGone,
  CircleProblem.nameRefused => strings.circleProblemNameRefused,
  CircleProblem.unreachable =>
    deleting
        ? strings.circleProblemDeleteUnreachable
        : strings.circleProblemUnreachable,
};
