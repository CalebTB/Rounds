import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Send, beside the message box (MvpChat): a `tap-min` circle with the
/// arrow, `fill` and `text-subtle` while off, `plum` and `on-plum` once
/// there is something to send. It fills with a fade in `durationFast`
/// (Motion 21, "Send fills plum once there's a draft"), the fast crossfade
/// with Reduce Motion on too.
class ChatSendButton extends StatelessWidget {
  const ChatSendButton({super.key, required this.onSend});

  /// Null while there is nothing to send.
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = onSend != null;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return Pressable(
      onTap: onSend,
      semanticLabel: AppLocalizations.of(context).chatSend,
      child: KeptTween<double>(
        tween: Tween(end: on ? 1 : 0),
        duration: fade.duration,
        curve: fade.curve,
        builder: (context, filled, _) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(c.fill, c.plum, filled),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.tapMin,
              minHeight: AppSizes.tapMin,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AppIcon(
                AppIcons.send,
                size: ComponentAmounts.chatSendIcon,
                color: Color.lerp(c.textSubtle, c.onPlum, filled),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
