import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_emoji.dart';
import 'chat_emoji_keyboard.dart';
import 'chat_reaction.dart';

/// The hold menu's seventh spot at work (limits-1, Builds 3, Motion 74):
/// whether the phone's emoji keyboard or picker is open from it, what it
/// gave, and the runs the menu draws as that changes.
///
/// [start] opens the keyboard. One emoji from it goes to [onEmoji], once,
/// and the keyboard is put away. Anything else, a letter from a keyboard
/// switched to letters, sends nothing: [letter] turns true, and the menu
/// says "That's a letter." under the message (Decided 10). [stop] puts
/// everything back, as when Rounds+ ends while it is open.
///
/// With [moves] false (Reduce Motion) each run is the fast crossfade's
/// length, and the menu fades where it would slide.
class ChatEmojiPicking extends ChangeNotifier {
  ChatEmojiPicking({
    required this.keyboard,
    required TickerProvider vsync,
    required bool moves,
    required this.onEmoji,
  }) : shift = AnimationController(
         vsync: vsync,
         duration: moves ? AppDurations.durationFast : MotionPlan.fade.duration,
         animationBehavior: ReduceMotion.behavior,
       ),
       rise = AnimationController(
         vsync: vsync,
         duration: moves ? AppDurations.durationBase : MotionPlan.fade.duration,
         animationBehavior: ReduceMotion.behavior,
       ),
       hint = AnimationController(
         vsync: vsync,
         duration: moves ? AppDurations.durationFast : MotionPlan.fade.duration,
         animationBehavior: ReduceMotion.behavior,
       ) {
    _heard = keyboard.typed.listen(_typed);
  }

  final EmojiKeyboard keyboard;
  final ValueChanged<EmojiReaction> onEmoji;

  /// The menu's actions fading away as the slot opens.
  final AnimationController shift;

  /// The picker's panel rising, where Rounds draws one. The iPhone's
  /// keyboard rises by itself.
  final AnimationController rise;

  /// The line about letters coming in.
  final AnimationController hint;

  late final StreamSubscription<String> _heard;
  bool _open = false;
  bool _letter = false;
  bool _given = false;

  /// Every run, for whoever lays the menu out as they go.
  late final Listenable runs = Listenable.merge([shift, rise, hint]);

  /// Whether the keyboard or picker is open from the seventh spot.
  bool get open => _open;

  /// Whether a letter was typed where an emoji was wanted.
  bool get letter => _letter;

  void start() {
    if (_open || _given) return;
    _open = true;
    shift.forward();
    rise.forward();
    unawaited(keyboard.open());
    notifyListeners();
  }

  void stop() {
    if (!_open) return;
    _open = false;
    _letter = false;
    shift.reverse();
    rise.reverse();
    hint.reverse();
    unawaited(keyboard.close());
    notifyListeners();
  }

  void _typed(String given) {
    if (!_open || _given) return;
    final text = given.trim();
    if (text.isEmpty) return;
    if (isOneEmoji(text)) {
      _given = true;
      unawaited(keyboard.close());
      onEmoji(EmojiReaction(text));
      return;
    }
    if (_letter) return;
    _letter = true;
    hint.forward();
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_heard.cancel());
    if (_open) unawaited(keyboard.close());
    shift.dispose();
    rise.dispose();
    hint.dispose();
    super.dispose();
  }
}
