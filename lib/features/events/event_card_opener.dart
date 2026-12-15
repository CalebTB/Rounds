import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../event/event_screen.dart';
import '../event/over_crew_chat.dart';

/// An event card that opens its event's page by growing into it (Motion 14
/// · Card to event page), on Home and the Events tab: the page opens on the
/// tab's own navigator, keeping the tab bar, its title and details rising
/// in as it does (`EventScreen.opening`). Its back names the tab it is in.
///
/// On a crew chat ([EventCardOpener.overCrewChat]) the page grows the same
/// way, over the chat, on the chat's navigator, with no tab bar, as the
/// chat has none, and its back names the crew chat (Caleb, Dec 15).
///
/// [card] builds the card with the tap that opens it; [radius] is its
/// corners. Keyed by the event, so Back finds the card wherever the list
/// has moved it, and the page fades out instead when it has gone.
class EventCardOpener extends StatelessWidget {
  EventCardOpener({
    required String this.tabRoot,
    required this.eventId,
    required this.card,
    this.radius = AppRadii.radiusMd,
  }) : crewChatGroupId = null,
       super(key: ValueKey(eventId));

  /// A card on the crew chat of [groupId].
  EventCardOpener.overCrewChat({
    required String groupId,
    required this.eventId,
    required this.card,
    this.radius = AppRadii.radiusMd,
  }) : tabRoot = null,
       crewChatGroupId = groupId,
       super(key: ValueKey(eventId));

  /// `AppRoutes.home` or `AppRoutes.events`, for the page's name; null on
  /// a crew chat.
  final String? tabRoot;
  final String eventId;
  final Widget Function(BuildContext context, VoidCallback open) card;
  final double radius;

  /// The group whose crew chat the card is on, or null for a card in a
  /// tab.
  final String? crewChatGroupId;

  @override
  Widget build(BuildContext context) {
    final groupId = crewChatGroupId;
    return CardOpener(
      settings: switch (tabRoot) {
        final root? => RouteSettings(name: AppRoutes.eventOn(root, eventId)),
        null => null,
      },
      page: (context) {
        final page = EventScreen(eventId: eventId, opening: true);
        if (groupId == null) return page;
        // The tab the crew chat sits over, Crew or Home, read as the page
        // opens, from the router's top screen, the crew chat then (a push
        // leaves the router's `uri` on the location under it).
        final location = GoRouter.of(
          context,
        ).routerDelegate.currentConfiguration.last.matchedLocation;
        return overCrewChat(
          tabRoot: AppRoutes.crewChatTabOf(location),
          groupId: groupId,
          child: page,
        );
      },
      radius: radius,
      card: card,
    );
  }
}
