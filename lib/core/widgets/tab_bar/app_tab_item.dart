import 'package:flutter/widgets.dart';

import '../icons/app_icons.dart';

/// One place in the tab bar, as the app shell lists it.
@immutable
class AppTabItem {
  const AppTabItem({
    required this.label,
    required this.icon,
    required this.currentIcon,
    this.showDot = false,
    this.semanticLabel,
    this.around = _asItIs,
  }) : assert(
         !showDot || semanticLabel != null,
         'A dot needs a label that says it in words, such as "Money, 1 new".',
       );

  /// The tab's name, from the strings file.
  final String label;

  /// The outline icon, shown while another tab is current.
  final AppIcons icon;

  /// The filled icon, shown while this tab is current.
  final AppIcons currentIcon;

  /// The `coral` dot: something on this tab needs you.
  final bool showDot;

  /// What a screen reader says for the tab. Defaults to [label].
  final String? semanticLabel;

  /// Wraps the tab's icon and label as the tab bar builds them, such as in
  /// the tour's anchor (tour-1); as they are unless given.
  final Widget Function(Widget tab) around;
}

Widget _asItIs(Widget tab) => tab;
