import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';

/// Opens [eventId]'s bring list inside the tab at [tabRoot], keeping the
/// tab bar, from the Bring list card on its event page (MvpEvent).
void openBring(
  BuildContext context, {
  required String tabRoot,
  required String eventId,
}) => unawaited(context.push(AppRoutes.bringOn(tabRoot, eventId)));
