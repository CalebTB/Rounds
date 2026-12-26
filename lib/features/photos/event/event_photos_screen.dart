import 'package:material_ui/material_ui.dart';

import '../../event/event_screen.dart';

/// An event opened on its Photos page (`AppRoutes.eventPhotosOn`,
/// `openEventPhotos`): the event screen, with its two pages turned to
/// Photos (V2PhotosAll). An event that has no Photos page shows its
/// Details.
class EventPhotosScreen extends StatelessWidget {
  const EventPhotosScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) =>
      EventScreen(eventId: eventId, onPhotos: true);
}
