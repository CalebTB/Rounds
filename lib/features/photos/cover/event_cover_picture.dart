import 'package:material_ui/material_ui.dart';

/// An event's cover: the one picture its host picked as its face, on
/// Home's Up next card, on a row of Home and Events, and at the top of
/// the event (V2HomeUpNextCover, V2EventsCovers, V2EventCoverUpcoming).
///
/// It fills whatever box it is given from its own middle, at any shape,
/// with no positioning step (V2CoverFits; Caleb, Dec 25, 2026). An event
/// with no cover draws nothing, so a caller asks first whether to leave
/// room for one.
///
/// Empty until photos-2 Part C builds it.
class EventCoverPicture extends StatelessWidget {
  const EventCoverPicture({super.key, required this.eventId});

  /// Whose cover it draws.
  final String eventId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
