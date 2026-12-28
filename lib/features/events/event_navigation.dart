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
/// the day and time to pick, Repeats at Never and Secret Santa off. A
/// circle's event opens on that circle (Sprint 16.7); one gone since falls
/// back to the group, as New event for a circle does.
void openEventAgain(BuildContext context, Event past) {
  final circleId = past.circleId;
  final location = circleId == null
      ? AppRoutes.newEvent
      : AppRoutes.newEventFor(circleId);
  unawaited(context.push(location, extra: EventCopy.of(past)));
}

/// Opens an event on its Photos page (V2PhotosAll, photos-1), pushed
/// inside the tab at [tabRoot], keeping the tab bar, as the event itself
/// opens: from the album and Home's Last weekend. An event with no Photos
/// page opens on its Details. Not from a chat, which covers the tabs: its
/// ask goes to `AppRoutes.eventPhotosOn` instead (photos-2, A10).
void openEventPhotos(
  BuildContext context, {
  required String tabRoot,
  required String eventId,
}) => unawaited(context.push(AppRoutes.eventPhotosOn(tabRoot, eventId)));
