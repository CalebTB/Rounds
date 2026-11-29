import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';

/// Opens Create event, full screen over the tabs, from the "+" on Home and
/// the Events tab, Home's Start and Start an event.
void openNewEvent(BuildContext context) =>
    unawaited(context.push(AppRoutes.newEvent));
