import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import 'search_providers.dart';
import 'search_repository.dart';
import 'search_results.dart';
import 'search_state.dart';

/// Runs one group's search page (`searchControllerProvider`): takes what
/// is typed, waits for typing to rest and for two letters, asks the
/// server and keeps the answer.
///
/// An answer to an older search is dropped. With no connection the search
/// waits, and goes out when the phone is back online. When the server
/// says the group has no Rounds+ now, it marks the search closed and has
/// the group's limits read again.
class SearchController extends Notifier<SearchState> {
  SearchController(this.groupId);

  final String groupId;

  Timer? _pause;

  /// Counts searches, so only the latest one's answer lands.
  int _asked = 0;

  @override
  SearchState build() {
    ref.onDispose(() => _pause?.cancel());
    ref.listen(isOnlineProvider, (before, now) {
      // Back online with a search still owed. The first word that the
      // phone is online is no coming back.
      final back = before?.value == false && now.value == true;
      if (back && state.phase == SearchPhase.waiting) {
        _pause?.cancel();
        unawaited(_search());
      }
    });
    return const SearchState();
  }

  bool get _online => ref.read(isOnlineProvider).value ?? true;

  /// The field now holds [text].
  void type(String text) {
    if (text == state.query) return;
    _pause?.cancel();
    _asked++;
    if (text.trim().isEmpty) {
      state = SearchState(query: text);
      return;
    }
    final next = state.copyWith(query: text, all: () => null);
    if (!next.canSearch) {
      // One letter: what was found stays up, and nothing is asked.
      state = next.copyWith(
        phase: next.results == null ? SearchPhase.idle : SearchPhase.found,
      );
      return;
    }
    state = next.copyWith(phase: SearchPhase.waiting);
    _pause = Timer(SearchAmounts.typingPause, () => unawaited(_search()));
  }

  /// Asks again after a search that didn't load.
  Future<void> retry() async {
    if (!state.canSearch) return;
    _pause?.cancel();
    state = state.copyWith(phase: SearchPhase.waiting);
    await _search();
  }

  /// Shows every [kind] found, and only that kind.
  void showAll(SearchKind kind) => state = state.copyWith(all: () => kind);

  /// Back to three of each.
  void showFewer() => state = state.copyWith(all: () => null);

  Future<void> _search() async {
    if (!ref.mounted || !state.canSearch) return;
    // No connection: the search waits here until the phone is back.
    if (!_online) return;
    final asked = ++_asked;
    final query = state.query;
    try {
      final results = await ref
          .read(searchRepositoryProvider)
          .search(groupId: groupId, query: query.trim());
      if (!ref.mounted || asked != _asked) return;
      state = state.copyWith(
        phase: SearchPhase.found,
        results: () => results,
        answered: query,
      );
    } on SearchFailure catch (failure) {
      if (!ref.mounted || asked != _asked) return;
      if (failure.problem == SearchProblem.plusOnly) {
        // Rounds+ ended: no word, the page closes, and the limits are
        // read again so the glass goes too (plan, Decided 17).
        state = state.copyWith(phase: SearchPhase.idle, closed: true);
        ref.invalidate(liveGroupLimitsProvider(groupId));
        return;
      }
      state = state.copyWith(
        phase: SearchPhase.failed,
        results: () => null,
        answered: '',
      );
    }
  }
}
