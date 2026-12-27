/// The amounts the Where sheet's recent places work with, where no token
/// names them (V2Where, Motion 79 · Recent places; Places piece 1).
///
/// Hand-written, each named once with where it comes from.
abstract final class PlaceAmounts {
  /// How many recent places the sheet offers (places-1, Builds 2: "up to
  /// five places the group has used").
  static const int shown = 5;

  /// How many of the group's newest events with a place are read to find
  /// them: enough that five different places turn up even when most
  /// events are at the same one or two.
  static const int eventsRead = 50;

  /// How many different places are kept on the phone for the next time
  /// the sheet opens: [shown], and those that step up when some are
  /// removed.
  static const int remembered = 20;

  /// How long the keyboard waits for the places to be read as the sheet
  /// opens, before it rises on the place's name as it does with none
  /// (V2WhereFirst). With places kept on the phone they are there at once
  /// and nothing waits.
  static const Duration keyboardWaits = Duration(seconds: 1);

  /// How long Undo stays by the heading after a place is removed
  /// (MotionPlaceRecent, "Undo shows for five seconds").
  static const Duration undoFor = Duration(seconds: 5);

  /// The size Undo pops in from (MotionPlaceRecent, `us: 0.6`).
  static const double undoPopFrom = 0.6;
}
