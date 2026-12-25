import 'package:material_ui/material_ui.dart';

/// An event opened on its Photos page (`AppRoutes.eventPhotosOn`). Empty
/// until photos-1 Part B gives the event screen its two pages; then this is
/// that screen, starting on Photos.
class EventPhotosScreen extends StatelessWidget {
  const EventPhotosScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) => const Scaffold();
}
