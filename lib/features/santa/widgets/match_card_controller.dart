import 'package:flutter/foundation.dart';

/// Whether your match card shows your match, for the screen to drive.
///
/// [reveal] and [hide] flip the card, as a tap on it and its Hide button
/// do. [reset] hides it at once, with no motion: call it whenever you
/// leave the screen, so the match is hidden again when you come back
/// (screen build notes, set 9).
class MatchCardController extends ChangeNotifier {
  bool _revealed = false;
  bool _jumps = false;

  /// Whether the match shows, or is turning to show.
  bool get revealed => _revealed;

  /// Whether the last change was [reset], which the card makes at once.
  bool get jumps => _jumps;

  void reveal() => _set(revealed: true, jumps: false);

  void hide() => _set(revealed: false, jumps: false);

  void reset() {
    _revealed = false;
    _jumps = true;
    notifyListeners();
  }

  void _set({required bool revealed, required bool jumps}) {
    if (revealed == _revealed) return;
    _revealed = revealed;
    _jumps = jumps;
    notifyListeners();
  }
}
