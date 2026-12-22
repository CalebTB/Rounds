import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';

import 'split_providers.dart';
import 'split_repository.dart';

/// How an offer was taken away on this phone, which says how its card
/// leaves Home (Motion 12 · Approve a request, Caleb, Dec 14, 2026).
enum SplitOfferExit {
  /// Not this time: the card slides off, then its room folds shut, as a
  /// declined request does.
  notThisTime,

  /// Split: the card folds away, as an approved request does, once Split
  /// the cost has closed and Home is back in view.
  split,
}

/// The offers taken away on this phone since they were read, by Not this
/// time or by a split, and how. Each goes from Home at once, before the
/// server answers.
final closedSplitOffersProvider =
    NotifierProvider.autoDispose<
      SplitOffersController,
      Map<String, SplitOfferExit>
    >(SplitOffersController.new);

/// Takes offers away: Not this time closes one on the server
/// (`SplitRepository.closeOffer`); a split needs no call, since the cost
/// closes it there. Holds the event ids taken away, and how, for Home to
/// take their cards away.
class SplitOffersController extends Notifier<Map<String, SplitOfferExit>> {
  @override
  Map<String, SplitOfferExit> build() {
    // A new read of the offers has the server's word on them.
    ref.listen(splitOffersProvider, (_, next) {
      if (next.hasValue && !next.isLoading) state = const {};
    });
    return const {};
  }

  /// Not this time on [eventId]'s offer. Returns null once it closed, or
  /// why it didn't, and then the offer comes back. Gives up after
  /// `LoadingTiming.giveUpAfter`, as `offline`.
  Future<MoneyFailureKind?> notThisTime(String eventId) async {
    if (state.containsKey(eventId)) return null;
    state = {...state, eventId: SplitOfferExit.notThisTime};
    try {
      await ref
          .read(splitRepositoryProvider)
          .closeOffer(eventId)
          .timeout(LoadingTiming.giveUpAfter);
      return null;
    } on MoneyFailure catch (failure) {
      _putBack(eventId);
      return failure.kind;
    } on TimeoutException {
      _putBack(eventId);
      return MoneyFailureKind.offline;
    }
  }

  void _putBack(String eventId) {
    if (ref.mounted) state = {...state}..remove(eventId);
  }

  /// The event was split: its offer goes, and the offers are read again.
  void split(String eventId) {
    state = {...state, eventId: SplitOfferExit.split};
    ref.invalidate(splitOffersProvider);
  }
}
