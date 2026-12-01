import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import 'event.dart';
import 'event_copy.dart';

/// Opens Create event, full screen over the tabs, from the New event
/// sheet's Set a date (the "+" on Home and the Events tab), Home's Start
/// and Start an event.
void openNewEvent(BuildContext context) =>
    unawaited(context.push(AppRoutes.newEvent));

/// Opens Start a poll, full screen over the tabs, from the New event
/// sheet's Poll the group (Sprint 7).
void openNewPoll(BuildContext context) =>
    unawaited(context.push(AppRoutes.newPoll));

/// Opens Create event filled in from [past], from a past event's Do it
/// again (Sprint 5, decision 11): its name, place, address and note, with
/// the day and time to pick, Repeats at Never and Secret Santa off.
void openEventAgain(BuildContext context, Event past) =>
    unawaited(context.push(AppRoutes.newEvent, extra: EventCopy.of(past)));
