import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../event/event_screen.dart';

/// An event card that opens its event's page by growing into it (Motion 14
/// · Card to event page), on Home and the Events tab: the page opens on the
/// tab's own navigator, keeping the tab bar, its title and details rising
/// in as it does (`EventScreen.opening`). Its back names the tab it is in.
///
/// [card] builds the card with the tap that opens it; [radius] is its
/// corners. Keyed by the event, so Back finds the card wherever the list
/// has moved it, and the page fades out instead when it has gone.
class EventCardOpener extends StatelessWidget {
  EventCardOpener({
    required this.tabRoot,
    required this.eventId,
    required this.card,
    this.radius = AppRadii.radiusMd,
  }) : super(key: ValueKey(eventId));

  /// `AppRoutes.home` or `AppRoutes.events`, for the page's name.
  final String tabRoot;
  final String eventId;
  final Widget Function(BuildContext context, VoidCallback open) card;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CardOpener(
      settings: RouteSettings(name: AppRoutes.eventOn(tabRoot, eventId)),
      page: (context) => EventScreen(eventId: eventId, opening: true),
      radius: radius,
      card: card,
    );
  }
}
