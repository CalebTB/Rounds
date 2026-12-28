import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_jump.dart';
import 'chat_scroll_controller.dart';

/// Where the reader is in a chat: the thread's scroll and its jumps, on
/// the newest messages or, with [foundId], on the message a search result
/// opened the chat for (search-1 Part C, Motion 77 · A result opens).
///
/// Going from an old message to the newest is a new place, which the
/// thread crossfades to ([ChatPlaceFade]).
class ChatPlace {
  ChatPlace({this.foundId})
    : scroll = ChatScrollController(opensOnNewest: foundId == null);

  /// The message the thread opens on; null for the newest.
  final String? foundId;
  final ChatScrollController scroll;
  late final ChatJump jump = ChatJump(scroll);

  bool _arrived = false;
  bool _disposed = false;

  /// Called as the thread is first built, and nothing after that: puts it
  /// on the found message before the chat has slid in, and once it is in
  /// the message glows and the round arrow comes (Motion 77).
  void arrive(BuildContext context) {
    final id = foundId;
    if (id == null || _arrived) return;
    _arrived = true;
    unawaited(_arrive(id, ModalRoute.of(context)?.animation));
  }

  Future<void> _arrive(String id, Animation<double>? slide) async {
    await jump.land(id);
    await _over(slide);
    if (!_disposed) jump.glow(id);
  }

  /// Done once [slide] isn't running.
  static Future<void> _over(Animation<double>? slide) {
    if (slide == null || !slide.isAnimating) return Future.value();
    final over = Completer<void>();
    void heard(AnimationStatus status) {
      if (status.isAnimating || over.isCompleted) return;
      slide.removeStatusListener(heard);
      over.complete();
    }

    slide.addStatusListener(heard);
    return over.future;
  }

  /// Tells the scroll whether the thread's last row is the chat's newest
  /// message, as it isn't in the [past]. Got to by reading on, it is only
  /// so from the next frame: the rows that just came in under the reader
  /// don't take them along.
  void holdsNewest({required bool past}) {
    if (past) {
      scroll.holdsNewest = false;
    } else if (!scroll.holdsNewest) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => scroll.holdsNewest = true,
      );
    }
  }

  void dispose() {
    _disposed = true;
    jump.dispose();
    scroll.dispose();
  }
}

/// The thread at [place], crossfading to the next one ("the chat
/// crossfades to today", Fade, `durationFast`), which Reduce Motion keeps
/// as it is.
class ChatPlaceFade extends StatelessWidget {
  const ChatPlaceFade({super.key, required this.place, required this.child});

  final ChatPlace place;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      switchOutCurve: fade.curve,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: KeyedSubtree(key: ObjectKey(place), child: child),
    );
  }
}
