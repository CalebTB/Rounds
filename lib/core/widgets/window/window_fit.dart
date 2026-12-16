import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';

/// How a window and what is around it are laid out (Window README,
/// "Rules"; V2WhatsNew, V2WhatsNewLarge).
enum WindowLayout {
  /// Everything fits: the window sits between its peeking neighbours.
  deck,

  /// The window won't fit beside the peeks, as at the largest text sizes:
  /// the neighbours step out, the window takes the full width and the
  /// height between the heading and the footer, and its content scrolls
  /// inside it.
  fills,

  /// Not even the heading and the footer leave the window room for half
  /// its picture, as at the largest text on the smallest phone: the
  /// neighbours step out and the heading, the window and the footer scroll
  /// together, so nothing is cut off.
  scrolls,
}

/// The layout a frame is given, for its body and its footer.
@immutable
class WindowFit {
  const WindowFit(this.layout);

  final WindowLayout layout;

  /// True when the neighbours peek in beside the window.
  bool get peeks => layout == WindowLayout.deck;

  /// True when the window's content scrolls inside it.
  bool get fills => layout == WindowLayout.fills;

  /// How far the heading, the window and the footer sit from each side:
  /// room for a neighbour to peek in, or only the screen's margin.
  double get inset => layout == WindowLayout.deck
      ? WhatsNewAmounts.sideInset
      : AppSpacing.space4;

  /// The gap between the heading, the window and the footer.
  double get gap =>
      layout == WindowLayout.deck ? AppSpacing.space6 : AppSpacing.space4;

  /// The least height a filling window keeps in a room [width] wide: its
  /// padding and half its picture (16:9 across the window, which never
  /// shrinks), enough to see what the card shows and that it scrolls.
  /// With less, the frame scrolls whole.
  static double leastFillingWindow(double width) {
    const filling = WindowFit(WindowLayout.fills);
    final inner = width - 2 * filling.inset - 2 * AppSpacing.space4;
    return inner / WhatsNewAmounts.pictureAspect / 2 + 2 * AppSpacing.space4;
  }
}
