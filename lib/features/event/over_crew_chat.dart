import 'package:material_ui/material_ui.dart';

import 'event_tab.dart';

/// [child], an event page or a page it opens, over the crew chat of
/// [groupId], opened over the tab at [tabRoot], on the router's root
/// navigator, with no tab bar, as the chat
/// has none (Caleb, Dec 15). It brings its own page behind it, as a tab's
/// page has the shell's, so its words are drawn in the app's style rather
/// than Flutter's underlined fallback; and it names where it sits
/// (`EventTab.overCrewChat`), so its back reads "Crew chat" and what it
/// opens opens over the crew chat too.
Widget overCrewChat({
  required String tabRoot,
  required String groupId,
  required Widget child,
}) => Scaffold(
  body: EventTabScope(
    tab: EventTab.overCrewChat(tabRoot: tabRoot, groupId: groupId),
    child: child,
  ),
);
