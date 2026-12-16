import 'package:flutter/widgets.dart';

/// Something shown once Home has arrived on a plain cold start, such as
/// What's new, and later the tour (`tour-1`).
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

  /// Shows it over Home, completing once it has closed.
  Future<void> show(BuildContext context);
}
