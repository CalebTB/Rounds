import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// Google's emoji picker (`androidx.emoji2:emoji2-emojipicker`), drawn as
/// a panel under the lifted message while the hold menu's seventh spot is
/// open on Android (V2EmojiPickDroid). The view itself is made in
/// `EmojiPicker.kt`; each emoji picked reaches the menu through
/// `EmojiKeyboard.typed`.
///
/// Flutter draws the view into its own picture (`AndroidView`), so the
/// menu's blur and fades work around it (the emoji test's Way 1).
///
/// It stands on the menu's `surface` panel, and is sent that colour when
/// it is made. The view makes itself light or dark from that colour, so
/// it follows the app's own Appearance choice and not only the phone's. A
/// new one is made when the colour changes, since the view reads it once.
class ChatEmojiPicker extends StatelessWidget {
  const ChatEmojiPicker({super.key});

  /// The view's name on the phone's own side.
  static const viewType = 'rounds/emoji_picker';

  @override
  Widget build(BuildContext context) {
    final ground = context.colors.surface;
    return SafeArea(
      top: false,
      child: AndroidView(
        key: ValueKey(ground),
        viewType: viewType,
        creationParams: <String, Object?>{'ground': ground.toARGB32()},
        creationParamsCodec: const StandardMessageCodec(),
        // The picker scrolls and holds: every touch on it is its own.
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          const Factory<OneSequenceGestureRecognizer>(
            EagerGestureRecognizer.new,
          ),
        },
      ),
    );
  }
}
