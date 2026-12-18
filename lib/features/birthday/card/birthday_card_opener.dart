import 'package:material_ui/material_ui.dart';

/// Opens a birthday card over what is on screen (Motion 49, Builds 13 and
/// 14): from the envelope in the window at its start, or, [fromWindow],
/// from Home's card or a card on your profile, starting at the window.
///
/// Read through `birthdayCardOpenerProvider`, so the parts that open it
/// (E's envelope show, Home's card and Birthday cards) can put a fake in
/// its place in their tests.
///
/// A stub from Part G: Part D fills it. Until then it shows nothing and
/// completes at once.
class BirthdayCardOpener {
  const BirthdayCardOpener();

  /// Shows [planId]'s card and completes once it has closed. Telling the
  /// server it was opened (`markOpened`) is D's, from Open it.
  Future<void> open(
    BuildContext context,
    String planId, {
    bool fromWindow = false,
  }) async {}
}
