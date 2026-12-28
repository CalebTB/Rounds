import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'found_event_row.dart';
import 'found_message_row.dart';
import 'found_place_row.dart';
import 'search_card.dart';
import 'search_results.dart';
import 'search_section.dart';

/// What a search found (V2SearchResults): each kind under its heading, in
/// the order [kinds] gives, three of each with "Show all" for more; or,
/// once one is shown in full ([all]), that kind alone with "Show fewer"
/// (V2SearchAll), and a line under it when the server had more than it
/// sent (V2SearchMore).
class SearchResultsView extends StatelessWidget {
  const SearchResultsView({
    super.key,
    required this.groupId,
    required this.results,
    required this.query,
    required this.kinds,
    required this.all,
    required this.onShowAll,
    required this.onShowFewer,
    required this.onOpenEvent,
    required this.onOpenMessage,
    required this.onOpenPlace,
  });

  final String groupId;
  final SearchResults results;

  /// What was typed for [results], to mark.
  final String query;
  final List<SearchKind> kinds;
  final SearchKind? all;
  final ValueChanged<SearchKind> onShowAll;
  final VoidCallback onShowFewer;
  final ValueChanged<FoundEvent> onOpenEvent;
  final ValueChanged<FoundMessage> onOpenMessage;
  final ValueChanged<FoundPlace> onOpenPlace;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final shown = all;
    final first = kinds.where((kind) => results.count(kind) > 0).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        for (final kind in kinds)
          if (results.count(kind) > 0 && (shown == null || shown == kind)) ...[
            SearchSectionHeading(
              title: switch (kind) {
                SearchKind.events => strings.searchKindEvents,
                SearchKind.messages => strings.searchKindMessages,
                SearchKind.places => strings.searchKindPlaces,
              },
              action: shown == kind
                  ? strings.searchShowFewer
                  : results.count(kind) > SearchAmounts.shownOfEach
                  ? strings.searchShowAll(results.count(kind))
                  : null,
              onAction: shown == kind ? onShowFewer : () => onShowAll(kind),
              centred: shown == kind,
              announced: kind == (shown ?? first),
            ),
            SearchCard(children: _rows(kind, full: shown == kind)),
            if (shown == kind && results.hasMore(kind))
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space6,
                  vertical: AppSpacing.space4,
                ),
                child: Text(
                  strings.searchNewestOnly(results.count(kind)),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.footnote.copyWith(
                    color: context.colors.textMuted,
                  ),
                ),
              ),
          ],
      ],
    );
  }

  List<Widget> _rows(SearchKind kind, {required bool full}) {
    Iterable<T> some<T>(List<T> found) =>
        full ? found : found.take(SearchAmounts.shownOfEach);
    return switch (kind) {
      SearchKind.events => [
        for (final event in some(results.events))
          FoundEventRow(
            key: ValueKey(event.id),
            event: event,
            query: query,
            onOpen: () => onOpenEvent(event),
          ),
      ],
      SearchKind.messages => [
        for (final message in some(results.messages))
          FoundMessageRow(
            key: ValueKey(message.id),
            groupId: groupId,
            message: message,
            query: query,
            onOpen: () => onOpenMessage(message),
          ),
      ],
      SearchKind.places => [
        for (final place in some(results.places))
          FoundPlaceRow(
            key: ValueKey(place.lastEventId),
            place: place,
            query: query,
            onOpen: () => onOpenPlace(place),
          ),
      ],
    };
  }
}
