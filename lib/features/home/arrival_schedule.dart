import 'package:flutter/foundation.dart';

import '../../core/theme/theme.dart';

/// When Home's content plays its part of Motion 23 · First arrival on
/// Home, counted from the moment the content shows.
///
/// Motion 23 runs on one clock from the moment Home opens: the last setup
/// step fades (`durationFast`), then the title, the card and the steps
/// start rising a `durationStagger` apart, the tab bar slides up from the
/// third, and the toast lands once the tab bar is up. The top bar, the
/// title and the tab bar are there from the start; the card and the steps
/// wait on the group's first read.
///
/// When that read lands in time the content keeps its turn. When it lands
/// late, after the skeleton has shown, it doesn't wait again: the card
/// rises at once, in the skeleton's place (Loading README, "When content
/// lands, rows rise in"), the steps one stagger after it, and the toast
/// comes once they are in and the tab bar is up.
@immutable
class ArrivalSchedule {
  const ArrivalSchedule._({required this.blocksWait, required this.toastWait});

  /// For content that shows [late] after Home opened.
  factory ArrivalSchedule.after(Duration late) {
    final blocksWait = _atLeastZero(_cardsTurn - late);
    final stepsIn =
        blocksWait + AppDurations.durationStagger + AppDurations.durationFast;
    final tabBarUp = _atLeastZero(window - late);
    return ArrivalSchedule._(
      blocksWait: blocksWait,
      toastWait: tabBarUp > stepsIn ? tabBarUp : stepsIn,
    );
  }

  /// The card's turn, from the moment Home opens: the setup step's fade,
  /// then two blocks (the top bar and title, then the card).
  static final Duration _cardsTurn =
      AppDurations.durationFast + AppDurations.durationStagger * 2;

  /// How long Motion 23 runs from the moment Home opens: until the tab bar
  /// is up (`TabBarArrival`), the toast's cue. Content that shows later
  /// than this is as late as can be.
  static final Duration window =
      AppDurations.durationFast +
      AppDurations.durationStagger * 3 +
      AppDurations.durationBase;

  /// How long the card waits before it rises. The steps wait one
  /// `durationStagger` more.
  final Duration blocksWait;

  /// How long the toast waits before it starts to rise.
  final Duration toastWait;

  static Duration _atLeastZero(Duration wait) =>
      wait.isNegative ? Duration.zero : wait;

  @override
  bool operator ==(Object other) =>
      other is ArrivalSchedule &&
      other.blocksWait == blocksWait &&
      other.toastWait == toastWait;

  @override
  int get hashCode => Object.hash(blocksWait, toastWait);

  @override
  String toString() =>
      'ArrivalSchedule(blocks after $blocksWait, '
      'toast after $toastWait)';
}
