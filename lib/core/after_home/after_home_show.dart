import 'package:flutter/widgets.dart';

/// Which way into Home opened the after-Home gate, so a show knows whether
/// to rise (tour-1, Builds 3).
enum AfterHomeDoor {
  /// A plain cold start that lands on a group's Home: the show is already
  /// there as the launch lifts, nothing rising (Caleb, Dec 16).
  coldStart,

  /// Home's first arrival after setup (Motion 23), once its "You're in"
  /// toast has gone and a beat has passed: the show rises (Motion 47).
  /// `tour-1` Part A opens this door; until then the gate passes
  /// [coldStart] only.
  afterSetup,
}

/// Something shown once Home has arrived, such as What's new or the
/// tour's offer (`tour-1`).
///
/// The after-Home gate asks each show in [order], lowest first, and shows
/// the first one that is due: at most one per open (whats-new-1, Builds 3
/// and Decided 7).
abstract interface class AfterHomeShow {
  /// Where the show stands in line. The tour's offer goes ahead of What's
  /// new, so it takes a lower number.
  int get order;

  /// Whether the show is due on this open.
  Future<bool> isDue();

  /// Shows it over Home through [door], completing once it has closed.
  Future<void> show(BuildContext context, AfterHomeDoor door);
}
