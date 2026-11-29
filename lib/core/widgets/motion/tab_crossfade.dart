import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'kept_animations.dart';

/// The tab bodies, one shown at a time, crossfading in `durationFast` when
/// the current tab changes. Nothing slides (Motion 9; TabBar README).
///
/// Every body stays built, so each tab keeps its scroll place and state.
/// The shell passes its tab bodies in tab order, for example go_router's
/// `StatefulShellRoute` branch navigators. A crossfade is already what
/// Reduce Motion asks for, so it is the same with the setting on.
class TabCrossfade extends StatelessWidget {
  const TabCrossfade({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          _TabLayer(current: i == index, child: children[i]),
      ],
    );
  }
}

class _TabLayer extends StatelessWidget {
  const _TabLayer({required this.current, required this.child});

  final bool current;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return KeptOpacity(
      opacity: current ? 1 : 0,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
      child: IgnorePointer(
        ignoring: !current,
        child: ExcludeSemantics(
          excluding: !current,
          child: ExcludeFocus(
            excluding: !current,
            child: TickerMode(enabled: current, child: child),
          ),
        ),
      ),
    );
  }
}
