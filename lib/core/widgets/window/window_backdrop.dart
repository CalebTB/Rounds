import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// What lies behind a window: the app blurred, under a veil of `bg`, the
/// same in light and dark so a heading on it reads in both. No scrim
/// (Window README, "Behind").
///
/// [shown] runs from 0 (the app as it is) to 1 (blurred and veiled), so the
/// blur comes in and clears with the window. A tap on it calls [onTap].
class WindowBackdrop extends StatelessWidget {
  const WindowBackdrop({super.key, required this.shown, this.onTap});

  final Animation<double> shown;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = context.colors.bg;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedBuilder(
        animation: shown,
        builder: (context, _) {
          final t = shown.value.clamp(0.0, 1.0);
          final sigma = WhatsNewAmounts.backdropBlur * t;
          return BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: ColoredBox(
              color: bg.withValues(alpha: WhatsNewAmounts.veilOpacity * t),
            ),
          );
        },
      ),
    );
  }
}
