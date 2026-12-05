import '../../core/auth/sign_in_failure.dart';
import '../../l10n/generated/app_localizations.dart';

/// What a problem toast says when the email's link couldn't be checked
/// (decision 28): too many tries says so, and anything else is the
/// connection.
String signInLinkFailure(AppLocalizations strings, SignInProblem problem) =>
    problem == SignInProblem.tooManyTries
    ? strings.signInTooManyTries
    : strings.signInLinkFailed;
