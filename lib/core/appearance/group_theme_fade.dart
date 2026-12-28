import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/while_shown.dart';
import '../theme/theme.dart';
import '../widgets/motion/reduce_motion.dart';
import 'group_theme_providers.dart';

/// Puts the look the app shows now (`shownGroupThemeProvider`) over every
/// screen under it, and crossfades to the next one when it changes
/// (themes-1, Builds 3 and 6): the group's owner picked another theme, or
/// another group, or a one-off, was switched to.
///
/// Only colours and shadows move, each from the old look's to the new
/// one's, over `duration-base` on `ease-settle`: nothing changes size or
/// place, so text never does. With Reduce Motion on it is a plain cut.
///
/// Light and dark still switch at once (Appearance, Sprint 14): the look
/// is read for the brightness around it on every build, and a fade that is
/// running when the brightness changes ends there.
///
/// It keeps the themes live while the app is in front
/// (`liveGroupThemesProvider`), so a friend's phone follows the owner's
/// pick without being opened again.
///
/// [theme] makes the app's theme for a look, light or dark, as the app
/// root gives its own to `MaterialApp`: the app's own look comes out as
/// it went in.
class GroupThemeFade extends ConsumerStatefulWidget {
  const GroupThemeFade({super.key, required this.theme, required this.child});

  /// The whole theme for a look in light or dark.
  final ThemeData Function(GroupTheme look, Brightness brightness) theme;

  final Widget child;

  @override
  ConsumerState<GroupThemeFade> createState() => _GroupThemeFadeState();
}

class _GroupThemeFadeState extends ConsumerState<GroupThemeFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: AppDurations.durationBase,
    animationBehavior: ReduceMotion.behavior,
    value: 1,
  );
  late final CurvedAnimation _eased = CurvedAnimation(
    parent: _run,
    curve: AppEasing.easeSettle,
  );

  /// The look shown, or faded to.
  late GroupTheme _look = ref.read(shownGroupThemeProvider);

  /// What the fade started from: the theme as it stood then. Null when no
  /// fade is running.
  ThemeData? _from;

  @override
  void dispose() {
    _eased.dispose();
    _run.dispose();
    super.dispose();
  }

  void _wear(GroupTheme next) {
    if (next == _look) return;
    final from = _shown(Theme.of(context).brightness);
    setState(() {
      _look = next;
      _from = from;
    });
    if (ReduceMotion.isOn(context)) {
      _end();
    } else {
      _run.forward(from: 0).whenCompleteOrCancel(_settled);
    }
  }

  void _end() {
    _run.value = 1;
    _settled();
  }

  void _settled() {
    if (!mounted || _run.value < 1 || _from == null) return;
    setState(() => _from = null);
  }

  /// The theme on screen now: [_look]'s, or part-way to it from [_from].
  ThemeData _shown(Brightness brightness) {
    final from = _from;
    final worn = widget.theme(_look, brightness);
    if (from == null || _run.value >= 1) return worn;
    return ThemeData.lerp(from, worn, _eased.value);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(shownGroupThemeProvider, (_, next) => _wear(next));
    // Light or dark, as the app's own theme around this says.
    final brightness = Theme.of(context).brightness;
    final from = _from;
    if (from != null && from.brightness != brightness) {
      // Light and dark switch at once: the fade ends where it was going.
      _from = null;
      _run.value = 1;
    }
    // One shape always, at rest and in a fade, so the screens under it
    // are never built again from scratch.
    return AnimatedBuilder(
      animation: _eased,
      builder: (context, child) =>
          Theme(data: _shown(brightness), child: child!),
      child: WhileShown(listen: liveGroupThemesProvider, child: widget.child),
    );
  }
}
