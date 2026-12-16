import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_scroll_controller.dart';

/// Tapping a reply's quote takes the thread to the original (Motion 41 ·
/// Jump to the original): the thread glides there (Glide, `durationBase`),
/// the original glows lavender, then fades (`ChatJumpGlow`), and the "Back
/// to newest" pill pops in to glide back down to where you were.
///
/// An original older than what is loaded is read back to first, a page at
/// a time, then glided to. One the thread can't find does nothing.
///
/// With Reduce Motion on the thread jumps without the glide, and the glow
/// crossfades.
class ChatJump extends ChangeNotifier {
  ChatJump(this.scroll);

  final ChatScrollController scroll;

  /// Each sent message's bubble on screen, by its id ([ChatJumpGlow]).
  final _targets = <String, BuildContext>{};

  bool _going = false;
  bool _reaching = false;
  String? _glowing;
  int _glowRun = 0;
  double? _backTo;

  /// Whether the thread lays out rows well beyond what shows, so the
  /// original has a place to glide to.
  bool get reaching => _reaching;

  /// The message glowing now, and which glow it is: a second jump to the
  /// same message glows again.
  String? get glowing => _glowing;
  int get glowRun => _glowRun;

  /// Where "Back to newest" glides to, or null while it doesn't show.
  double? get backTo => _backTo;

  void register(String messageId, BuildContext context) =>
      _targets[messageId] = context;

  void unregister(String messageId, BuildContext context) {
    if (_targets[messageId] == context) _targets.remove(messageId);
  }

  /// Takes the thread to [messageId]. [loaded] says whether the thread has
  /// it, [loadOlder] reads the page before the oldest (false when it
  /// failed), and [oldestId] is the oldest message's id.
  Future<void> go(
    String messageId, {
    required bool Function(String messageId) loaded,
    required Future<bool> Function() loadOlder,
    required String? Function() oldestId,
  }) async {
    if (_going) return;
    _going = true;
    final from = scroll.hasClients ? scroll.position.pixels : null;
    try {
      for (
        var page = 0;
        !loaded(messageId) && page < ChatReplyAmounts.jumpMostPages;
        page++
      ) {
        final before = oldestId();
        if (!await loadOlder() || oldestId() == before) break;
      }
      if (!loaded(messageId)) return;
      _reaching = true;
      notifyListeners();
      await WidgetsBinding.instance.endOfFrame;
      final target = _targets[messageId];
      if (target == null || !target.mounted) return;
      final still = ReduceMotion.isOn(target);
      await Scrollable.ensureVisible(
        target,
        alignment: 0.5,
        duration: still ? Duration.zero : AppDurations.durationBase,
        curve: AppEasing.easeGlide,
      );
      _glowing = messageId;
      _glowRun++;
      _backTo = from;
    } finally {
      _going = false;
      _reaching = false;
      notifyListeners();
    }
  }

  /// "Back to newest": glides back down to where the thread was before the
  /// jump, or to the newest when it was there.
  Future<void> back(BuildContext context) async {
    final to = _backTo;
    _backTo = null;
    notifyListeners();
    if (to == null || !scroll.hasClients) return;
    final position = scroll.position;
    if (to <= position.minScrollExtent + AppSpacing.space1) {
      return scroll.toNewest(context);
    }
    if (ReduceMotion.isOn(context)) {
      scroll.jumpTo(to);
    } else {
      await scroll.animateTo(
        to,
        duration: AppDurations.durationBase,
        curve: AppEasing.easeGlide,
      );
    }
  }

  /// The reader is back at the newest: "Back to newest" has done its job.
  void reachedNewest() {
    if (_backTo == null || _going) return;
    _backTo = null;
    notifyListeners();
  }
}
