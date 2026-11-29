import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../brand/circles_mark.dart';
import '../brand/mark_colors.dart';
import '../motion/reduce_motion.dart';

/// The three places the loader is drawn (Loading README), each a size
/// token: in a working button, for pull to refresh, and on a slow start.
enum LoaderSize {
  button(AppSizes.iconMd),
  refresh(AppSizes.avatarMd),
  launch(AppSizes.avatarLg);

  const LoaderSize(this.box);

  final double box;
}

/// The circles loader, the only spinner in the app: the mark, breathing.
/// The circles drift apart and back while the lens narrows, one breath
/// every `durationLoader` (Motion 3).
///
/// With Reduce Motion on the circles hold still and only the overlap fades
/// in and out. Screen readers hear "Loading" once, not on every breath.
class CirclesLoader extends StatefulWidget {
  const CirclesLoader({
    super.key,
    required this.colors,
    this.size = LoaderSize.refresh,
    this.announce = true,
  });

  final MarkColors colors;
  final LoaderSize size;

  /// False where something around it already says what is happening:
  /// inside a button, by its label, or in pull to refresh ("Refreshing").
  final bool announce;

  @override
  State<CirclesLoader> createState() => _CirclesLoaderState();
}

class _CirclesLoaderState extends State<CirclesLoader>
    with SingleTickerProviderStateMixin {
  // Half a breath out, half back.
  late final AnimationController _breath = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationLoader ~/ 2,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    final mark = AnimatedBuilder(
      animation: _breath,
      builder: (context, _) {
        // The board breathes on ease-in-out; the token for slow in, slow out
        // is easeGlide.
        final t = AppEasing.easeGlide.transform(_breath.value);
        return CirclesMark(
          colors: widget.colors,
          size: widget.size.box,
          breath: still ? 0 : t,
          lensOpacity: still ? 1 - t : 1,
        );
      },
    );
    if (!widget.announce) return ExcludeSemantics(child: mark);
    return Semantics(
      label: AppLocalizations.of(context).loadingLabel,
      liveRegion: true,
      child: ExcludeSemantics(child: mark),
    );
  }
}
