import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../event/event_tab.dart';

/// [child], an event page or a page it opens, over the search at the path
/// [search], on the router's root navigator, with no tab bar, as search
/// has none (search-1). As `overCrewChat` does, it brings its own page
/// behind it, so its words are drawn in the app's style, and names where
/// it sits (`EventTab.overSearch`), so its back reads "Search" and what it
/// opens opens over the search too. It has its own toasts, as a tab's
/// pages have the shell's.
Widget overSearch({required String search, required Widget child}) => Scaffold(
  body: ToastHost(
    child: EventTabScope(tab: EventTab.overSearch(search), child: child),
  ),
);
