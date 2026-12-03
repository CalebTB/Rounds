import 'package:flutter/foundation.dart';

import 'inbox_item.dart';
import 'inbox_repository.dart';

/// The bell's list as Notifications shows it (MvpInbox): the rows, split
/// into New and Earlier by when the list was last opened before this
/// time, and which of them still wait on an answer from you, or on you
/// paying someone back.
@immutable
class InboxView {
  const InboxView({
    required this.items,
    required this.seenBefore,
    required this.waiting,
    this.owing = const {},
  });

  /// Newest first.
  final List<InboxItem> items;

  /// When the list was last opened before it opened this time, or null
  /// for never: every row after it is New. It stays the same while the
  /// list is open, through a pull down.
  final DateTime? seenBefore;

  /// The events whose RSVP, Secret Santa answer or poll vote is still
  /// yours to give.
  final Unanswered waiting;

  /// The people, among those behind a row that asks you to pay, you still
  /// owe something (Sprint 10).
  final Set<String> owing;

  bool get isEmpty => items.isEmpty;

  /// The rows written since the list was last opened, newest first.
  List<InboxItem> get fresh => [
    for (final item in items)
      if (item.isNewSince(seenBefore)) item,
  ];

  /// The rest, newest first.
  List<InboxItem> get earlier => [
    for (final item in items)
      if (!item.isNewSince(seenBefore)) item,
  ];

  /// Whether [item] asks for something you haven't given yet, so it
  /// carries its button (Reply, Vote for a date poll, or Pay while you
  /// still owe the person behind a new cost or a balance nudge).
  bool waitsOnYou(InboxItem item) => switch (item.asks) {
    InboxAsk.rsvp => waiting.rsvp.contains(item.eventId),
    InboxAsk.santa => waiting.santa.contains(item.eventId),
    InboxAsk.poll => waiting.poll.contains(item.eventId),
    InboxAsk.pay => owing.contains(item.actorId),
    null => false,
  };

  @override
  bool operator ==(Object other) =>
      other is InboxView &&
      listEquals(other.items, items) &&
      other.seenBefore == seenBefore &&
      setEquals(other.waiting.rsvp, waiting.rsvp) &&
      setEquals(other.waiting.santa, waiting.santa) &&
      setEquals(other.waiting.poll, waiting.poll) &&
      setEquals(other.owing, owing);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items),
    seenBefore,
    Object.hashAllUnordered(waiting.rsvp),
    Object.hashAllUnordered(waiting.santa),
    Object.hashAllUnordered(waiting.poll),
    Object.hashAllUnordered(owing),
  );
}
