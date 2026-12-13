import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/setup/setup_gate.dart';
import '../money/money_providers.dart';
import '../money/money_scope.dart';
import 'inbox_item.dart';
import 'inbox_providers.dart';
import 'inbox_view.dart';

/// Where Notifications' load stands: what it shows, whether a load runs,
/// and whether the first one failed with nothing to show (`LoadView`).
@immutable
class InboxState {
  const InboxState({this.view, this.working = false, this.failed = false});

  final InboxView? view;
  final bool working;
  final bool failed;
}

/// Notifications while it is open (MvpInbox; build notes, set 8: "Opening
/// it clears the red dot").
final inboxProvider = NotifierProvider.autoDispose<InboxController, InboxState>(
  InboxController.new,
);

/// Opens the list: marks it seen, which clears the bell's dot, and splits
/// the rows into New and Earlier by when it was seen before
/// (`mark_inbox_seen` returns that). Then it reads the rows, and which of
/// them still wait on your answer, or on you paying back the person
/// behind them (Sprint 10).
///
/// Every read marks the list seen, so the dot never comes back for a row
/// that has shown, but the split is the first mark's: a retry after a
/// failed first load, or a pull down, keeps the New and Earlier the list
/// opened with, and a row that came since is New.
class InboxController extends Notifier<InboxState> {
  /// Set once the opening mark has landed.
  bool _opened = false;
  DateTime? _seenBefore;

  @override
  InboxState build() {
    unawaited(_load());
    return const InboxState(working: true);
  }

  /// Tries a failed or given-up first load again.
  void retry() {
    state = InboxState(view: state.view, working: true, failed: state.failed);
    unawaited(_load());
  }

  /// Reads the list again for a pull down, keeping what shows. Throws when
  /// it fails, so the toast says so.
  Future<void> refresh() async {
    final view = await _read();
    if (ref.mounted) state = InboxState(view: view);
  }

  Future<void> _load() async {
    try {
      final view = await _read();
      if (ref.mounted) state = InboxState(view: view);
    } on Exception {
      if (ref.mounted) state = InboxState(view: state.view, failed: true);
    }
  }

  Future<InboxView> _read() async {
    final inbox = ref.read(inboxRepositoryProvider);
    final now = ref.read(clockProvider).now();
    final personId = ref.read(currentPersonProvider)?.id;
    final seenBefore = await inbox.markSeen();
    if (!_opened) {
      _opened = true;
      _seenBefore = seenBefore;
    }
    // The dot clears: everything up to now is seen.
    if (ref.mounted) ref.invalidate(inboxNewCountProvider);
    final items = await inbox.recent();
    final rsvp = _eventsAsking(items, InboxAsk.rsvp);
    final santa = _eventsAsking(items, InboxAsk.santa);
    final poll = _eventsAsking(items, InboxAsk.poll);
    final waiting = personId == null
        ? (rsvp: <String>{}, santa: <String>{}, poll: <String>{})
        : await inbox.unanswered(
            personId: personId,
            rsvpEvents: rsvp,
            santaEvents: santa,
            pollEvents: poll,
            now: now,
          );
    return InboxView(
      items: items,
      seenBefore: _seenBefore,
      waiting: waiting,
      owing: await _owing(items),
    );
  }

  /// Which of the people behind a row that asks you to pay you still owe
  /// something, read from your balances (`MoneyRepository.overview`) only
  /// when a row asks. When they can't be read, no row carries Pay: each
  /// still opens Settle up, which says where things stand.
  Future<Set<String>> _owing(List<InboxItem> items) async {
    final payees = {
      for (final item in items)
        if (item.asks == InboxAsk.pay) ?item.actorId,
    };
    final groupId = ref.read(currentGroupIdProvider);
    if (payees.isEmpty || groupId == null) return const {};
    try {
      final overview = await ref
          .read(moneyRepositoryProvider)
          .overview(MoneyScope.group(groupId));
      return {
        for (final balance in overview.balances)
          if (balance.youOweCents > 0 && payees.contains(balance.personId))
            balance.personId,
      };
    } on Exception {
      return const {};
    }
  }

  static Set<String> _eventsAsking(List<InboxItem> items, InboxAsk ask) => {
    for (final item in items)
      if (item.asks == ask) ?item.eventId,
  };
}
