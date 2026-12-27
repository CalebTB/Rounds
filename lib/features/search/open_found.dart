import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import 'search_results.dart';

/// Opens a found event's page over the search of [groupId] (Motion 10's
/// push): its back reads "Search" and comes back to the results as they
/// were left (`EventTab.overSearch`).
void openFoundEvent(
  BuildContext context, {
  required String groupId,
  required String eventId,
}) => unawaited(
  context.push(AppRoutes.eventOn(AppRoutes.search(groupId), eventId)),
);

/// Opens a found message in its chat, at the message. search-1 Part C
/// builds this (plan, Builds 3: "but for opening a message"); until it
/// does, tapping a message does nothing.
void openFoundMessage(
  BuildContext context, {
  required String groupId,
  required FoundMessage message,
}) {}
