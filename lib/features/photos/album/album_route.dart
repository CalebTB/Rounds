import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/tab_of_page.dart';
import '../../../l10n/generated/app_localizations.dart';

/// What the album was opened from, which its back button names: the Crew
/// tab's card (V2Album, "Crew"), or its row in Group settings.
enum AlbumFrom {
  crew,
  settings;

  /// Where the album's location keeps it.
  static const _query = 'from';

  /// What the album open at [context] was opened from, or null when its
  /// location doesn't say.
  static AlbumFrom? of(BuildContext context) {
    final wire = GoRouterState.of(context).uri.queryParameters[_query];
    return values.where((from) => from.name == wire).firstOrNull;
  }
}

/// Opens the album of the group [groupId] over the page at [context], in
/// the tab that page is in, so back comes here again.
Future<void> openAlbum(
  BuildContext context,
  String groupId, {
  required AlbumFrom from,
}) => context.push<void>(
  Uri(
    path: AppRoutes.albumOn(tabOfPage(context).path, groupId),
    queryParameters: {AlbumFrom._query: from.name},
  ).toString(),
);

/// What the back button of the album at [context] reads: the page under
/// it, or its tab when the location doesn't say.
String albumBackLabel(BuildContext context, AppLocalizations strings) =>
    switch (AlbumFrom.of(context)) {
      AlbumFrom.crew => strings.tabCrew,
      AlbumFrom.settings => strings.manageTitle,
      null => tabOfPage(context).label(strings),
    };

/// The tabs an event's Photos page opens inside (`_eventPhotosPage` in
/// `app_tabs.dart`). Money has none.
const _eventTabs = {AppRoutes.home, AppRoutes.events, AppRoutes.crew};

/// Opens the event [eventId] on its Photos page from the album at
/// [context] (Motion 56): over the album where the tab can, so back comes
/// to the album; from a tab with no event pages, in the Events tab.
void openAlbumEvent(BuildContext context, String eventId) {
  final tab = tabOfPage(context).path;
  if (_eventTabs.contains(tab)) {
    context.push<void>(AppRoutes.eventPhotosOn(tab, eventId));
  } else {
    context.go(AppRoutes.eventPhotosOn(AppRoutes.events, eventId));
  }
}
