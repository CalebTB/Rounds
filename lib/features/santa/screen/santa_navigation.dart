import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';

/// Opens [eventId]'s Secret Santa inside the tab at [tabRoot], keeping the
/// tab bar, from the card on its event page (MvpSantaEvent).
void openSanta(
  BuildContext context, {
  required String tabRoot,
  required String eventId,
}) => unawaited(context.push(AppRoutes.santaOn(tabRoot, eventId)));

/// Opens your wish list over [eventId]'s Secret Santa, after the draw
/// (MvpSantaMatch's Your wish list row).
void openSantaWish(
  BuildContext context, {
  required String tabRoot,
  required String eventId,
}) => unawaited(context.push(AppRoutes.santaWishOn(tabRoot, eventId)));
