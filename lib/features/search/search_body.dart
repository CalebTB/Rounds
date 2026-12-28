import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'open_found.dart';
import 'search_from.dart';
import 'search_intro.dart';
import 'search_place_sheet.dart';
import 'search_providers.dart';
import 'search_results.dart';
import 'search_results_view.dart';
import 'search_skeleton.dart';
import 'search_state.dart';
import 'search_states.dart';

/// Everything under the search field, for the group [groupId]: what
/// search finds before typing (V2SearchEmpty), the grey shapes while the
/// first answer is on its way (V2SearchLoading), the results
/// (V2SearchResults, V2SearchAll, V2SearchMore), nothing found
/// (V2SearchNothing), no connection (V2SearchOffline) or a search that
/// didn't load (V2SearchFailed).
///
/// One takes the other's place with a crossfade in `durationFast`
/// (Motion 76, "Results crossfade in place as you type"), which is the
/// fast crossfade with Reduce Motion on too. It scrolls, and scrolling
/// puts the keyboard away.
class SearchBody extends ConsumerStatefulWidget {
  const SearchBody({super.key, required this.groupId, required this.from});

  final String groupId;
  final SearchFrom from;

  @override
  ConsumerState<SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends ConsumerState<SearchBody> {
  final _messages = FoundMessageOpener();

  String get groupId => widget.groupId;

  @override
  void dispose() {
    _messages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = searchControllerProvider(groupId);
    final state = ref.watch(search);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final (Object key, Widget shown) = _shown(context, state, online);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        left: AppSpacing.space4,
        right: AppSpacing.space4,
        top: AppSpacing.space2,
        bottom: AppSpacing.space6 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        KeptSwitcher(
          duration: fade.duration,
          switchInCurve: fade.curve,
          switchOutCurve: fade.curve,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          child: KeyedSubtree(key: ValueKey(key), child: shown),
        ),
      ],
    );
  }

  /// What shows now, and a key that changes when something else should
  /// take its place.
  (Object, Widget) _shown(
    BuildContext context,
    SearchState state,
    bool online,
  ) {
    final controller = ref.read(searchControllerProvider(groupId).notifier);
    // A search that waits with no connection says so, whatever was found
    // before.
    if (!online && state.phase == SearchPhase.waiting) {
      return (SearchPhase.waiting, const SearchOffline());
    }
    if (state.phase == SearchPhase.failed) {
      return (SearchPhase.failed, SearchFailed(onRetry: controller.retry));
    }
    final results = state.results;
    if (results == null) {
      return state.phase == SearchPhase.waiting
          ? (#loading, SearchSkeleton(kinds: widget.from.order))
          : (SearchPhase.idle, const SearchIntro());
    }
    if (results.isEmpty) {
      return ((#nothing, state.answered), SearchNothing(query: state.answered));
    }
    return (
      (state.answered, state.all),
      SearchResultsView(
        groupId: groupId,
        results: results,
        query: state.answered,
        kinds: widget.from.order,
        all: state.all,
        onShowAll: controller.showAll,
        onShowFewer: controller.showFewer,
        onOpenEvent: (event) =>
            openFoundEvent(context, groupId: groupId, eventId: event.id),
        onOpenMessage: (message) => unawaited(
          _messages.open(context, groupId: groupId, message: message),
        ),
        onOpenPlace: (place) => _openPlace(context, place),
      ),
    );
  }

  Future<void> _openPlace(BuildContext context, FoundPlace place) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final latest = await showSearchPlaceSheet(context, place: place);
    if (latest && context.mounted) {
      openFoundEvent(context, groupId: groupId, eventId: place.lastEventId);
    }
  }
}
