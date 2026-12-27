import 'package:material_ui/material_ui.dart';

/// Lets the host pick [eventId]'s cover, from wherever a cover is set: the
/// Event cover row of the new and edit event screens, the host's menu on
/// the event, and a past event's menu (V2CreateCover, V2EventMenuUpcoming,
/// V2EventMenuPast).
///
/// An event with no cover goes straight to the phone's own photo library;
/// one that has a cover gets the menu to change or remove it first
/// (V2CoverPhone, V2CoverChange). Picking a picture is the whole step
/// (Motion 62).
///
/// Does nothing until photos-2 Part C builds it.
Future<void> pickEventCover(
  BuildContext context, {
  required String eventId,
}) async {}
