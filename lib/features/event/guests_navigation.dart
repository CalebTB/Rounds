import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';

/// Opens [eventId]'s guest list inside the tab at [tabRoot], keeping the
/// tab bar, from Who's coming's See all (MvpEvent to MvpGuests).
void openGuests(
  BuildContext context, {
  required String tabRoot,
  required String eventId,
}) => unawaited(context.push(AppRoutes.guestsOn(tabRoot, eventId)));
