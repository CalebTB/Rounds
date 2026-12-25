import '../../l10n/generated/app_localizations.dart';
import '../events/events_failure.dart';

/// What the problem toast says when Send poll didn't work: refused text
/// says so, as Create event's does, and a day already over says so; anything
/// else couldn't get through.
String pollSendProblemWords(AppLocalizations strings, EventsProblem problem) =>
    switch (problem) {
      EventsProblem.refused => strings.eventFormTextRefused,
      EventsProblem.dayPassed => strings.pollFormDayPassed,
      EventsProblem.notFound ||
      EventsProblem.notAMember ||
      EventsProblem.idTaken ||
      EventsProblem.cancelled ||
      EventsProblem.alreadyDrawn ||
      EventsProblem.polling ||
      EventsProblem.pollClosed ||
      EventsProblem.alreadyAnEvent ||
      EventsProblem.headcountClosed ||
      EventsProblem.nobodyIn ||
      EventsProblem.unreachable => strings.pollFormSendFailed,
    };
