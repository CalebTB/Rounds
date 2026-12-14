import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/events_failure.dart';
import 'event_from_headcount.dart';
import 'headcount.dart';

/// Make it an event (V2HeadcountHost; Chat piece 2, Builds 13 and 14):
/// opens New event filled in from [headcount] (V2CreateFromHeadcount),
/// rising over the crew chat as the form does (Motion 10).
///
/// Once it is made the form closes back to the chat (Motion 43): the
/// success haptic, and "Lake day is made. 4 people are Going." in a toast,
/// while the chat goes to its newest ([toNewest]) and reads again
/// ([readAgain]), and the grey line and the
/// event's card arrive in the thread as the headcount folds away. When it
/// can't be made any more, as someone made it first (RD065), the chat says
/// why, with Retry reading it again.
Future<void> makeHeadcountEvent(
  BuildContext context, {
  required Headcount headcount,
  required CrewGroup crew,
  required VoidCallback readAgain,
  required VoidCallback toNewest,
}) async {
  final words = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final saidIn = [
    for (final id in headcount.idsOf(HeadcountAnswer.yes))
      (
        name: crew.member(id)?.firstName ?? words.santaSomeoneWhoLeft,
        color: AvatarColor.forPerson(id),
        photo: null,
        id: id,
      ),
  ];
  final others = crew.members.where(
    (member) => headcount.answerOf(member.id) != HeadcountAnswer.yes,
  );
  final outcome = await GoRouter.of(context).push<HeadcountEventOutcome>(
    AppRoutes.newEvent,
    extra: EventFromHeadcount(
      headcountId: headcount.id,
      groupId: headcount.groupId,
      question: headcount.question,
      day: headcount.day,
      saidIn: saidIn,
      others: others.length,
    ),
  );
  switch (outcome) {
    case null:
      return;
    case HeadcountEventMade(:final title, :final going):
      unawaited(HapticFeedback.successNotification());
      toNewest();
      readAgain();
      toasts?.show(
        AppToastMessage.confirm(words.headcountEventMade(title, going)),
      );
    case HeadcountEventRefused(:final problem):
      readAgain();
      toasts?.show(
        AppToastMessage.problem(switch (problem) {
          EventsProblem.headcountClosed => words.headcountNowClosed,
          EventsProblem.nobodyIn => words.headcountNobodyInNow,
          _ => words.headcountAlreadyEvent,
        }, onRetry: readAgain),
      );
  }
}
