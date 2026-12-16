import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The plans this phone has just made from a message, by the message's
/// id, so they land in the chat with Motion 45 (A plan lands in the
/// chat): the grey line unfolds under the message it came from
/// (`MadeLineText`), and that message glows once (`PlanLandGlow`).
///
/// Whatever starts a plan from a message (the hold menu, piece 6's chips)
/// calls [land] once its form says something was made. The line and the
/// glow each play once per landing, however often their rows are built
/// again; friends' phones never land anything, so their line arrives like
/// any message (Motion 21).
class PlanLandings extends ChangeNotifier {
  final _lines = <String>{};
  final _glows = <String>{};
  final _made = <String>{};

  /// A plan was just made from [sourceId]'s message, on this phone.
  void land(String sourceId) {
    _lines.add(sourceId);
    _glows.add(sourceId);
    _made.add(sourceId);
    notifyListeners();
  }

  /// Whether this phone has made a plan from [sourceId]'s message since
  /// the app opened, so piece 6's chips under it can go.
  bool made(String sourceId) => _made.contains(sourceId);

  /// Whether the line under [sourceId] should land now: true once per
  /// landing.
  bool takeLine(String sourceId) => _lines.remove(sourceId);

  /// Whether [sourceId]'s message should glow now: true once per landing.
  bool takeGlow(String sourceId) => _glows.remove(sourceId);
}

/// This phone's landings, for as long as the app runs.
final planLandingsProvider = Provider<PlanLandings>((ref) {
  final landings = PlanLandings();
  ref.onDispose(landings.dispose);
  return landings;
});
