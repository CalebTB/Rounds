import 'package:flutter/foundation.dart';

import '../chat_plan/plan_action.dart';
import '../chat_plan/plan_reading.dart';

/// What one message of yours offers, and what's become of it (Chat piece
/// 6, Builds 4 and 5). Kept only in the thread on screen, never stored:
/// leaving the chat forgets it.
///
/// - A message offers chips only if it was seen waiting to send here
///   ([sentHere]): sent from this phone, while the chat was open.
/// - Once sent, it is read once ([read]).
/// - Using a chip takes that one away and leaves the other ([used]).
/// - Not now, or a newer message of yours, clears them all ([cleared]),
///   for good.
@immutable
class SuggestOffer {
  const SuggestOffer._({
    required this.sentHere,
    this.reading,
    this.offered = const [],
    this.usedActions = const {},
    this.over = false,
  });

  /// A message as the thread first shows it: [sentHere] when it is still
  /// waiting to send.
  const SuggestOffer.watching({required bool sentHere})
    : this._(sentHere: sentHere);

  /// Whether it was seen waiting to send, on this phone.
  final bool sentHere;

  /// What the plan reader found, once read; null before.
  final PlanReading? reading;

  /// What it offered when read, in the message's order.
  final List<PlanAction> offered;

  /// The chips used so far.
  final Set<PlanAction> usedActions;

  /// Whether Not now or a newer message cleared them.
  final bool over;

  /// Whether it is ready to be read: sent here, not yet read, not cleared.
  bool get waitsToRead => sentHere && reading == null && !over;

  /// What still shows: what was offered, less what was used.
  List<PlanAction> get lastShown =>
      offered.where((action) => !usedActions.contains(action)).toList();

  /// Whether any chip shows.
  bool get shows => !over && lastShown.isNotEmpty;

  SuggestOffer sawWaiting() => sentHere || over ? this : _copy(sentHere: true);

  SuggestOffer read(PlanReading reading, List<PlanAction> offered) =>
      _copy(reading: reading, offered: offered);

  SuggestOffer used(PlanAction action) =>
      _copy(usedActions: {...usedActions, action});

  SuggestOffer cleared() => over ? this : _copy(over: true);

  SuggestOffer _copy({
    bool? sentHere,
    PlanReading? reading,
    List<PlanAction>? offered,
    Set<PlanAction>? usedActions,
    bool? over,
  }) => SuggestOffer._(
    sentHere: sentHere ?? this.sentHere,
    reading: reading ?? this.reading,
    offered: offered ?? this.offered,
    usedActions: usedActions ?? this.usedActions,
    over: over ?? this.over,
  );
}
