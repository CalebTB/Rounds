import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../brand/mark_colors.dart';

/// The three button sizes (Button README).
enum AppButtonSize { large, medium, small }

/// The button tones (Button README, Tones).
enum AppButtonTone {
  /// `plum` with `on-plum`. The default main action.
  primary,

  /// `coral` with `on-coral`. Once per screen at most.
  accent,

  /// `fill` with `text`. The alternative next to a primary.
  secondary,

  /// No ground, `text`. Skip and dismiss.
  ghost,

  /// `sunny` with `on-sunny`. Gift and birthday actions only.
  sunny,

  /// `danger` with `on-danger`. The final confirm of something that can't
  /// be undone.
  danger,

  /// `fill` with `danger` text. A removable item in a row.
  dangerQuiet,

  /// `surface` with `text`. An action on a plum card, as Hide on your
  /// Secret Santa match (MvpSantaRevealed).
  surface,

  /// No ground, `on-plum`. A ghost on a plum screen, as Log in on Welcome
  /// (MvpWelcome).
  onPlum,

  /// No ground, `text-muted`. A ghost that steps back from the main
  /// action, as Use a different email (MvpCode, MvpCodeWrong).
  quiet,
}

/// What a button of one tone paints: its ground, its words and icon, and
/// the loader that takes the icon's place while it works.
@immutable
class ButtonColors {
  const ButtonColors({
    required this.ground,
    required this.ink,
    required this.loader,
  });

  /// `fill` with `text-subtle`, whatever the tone.
  factory ButtonColors.disabled(AppColors c) => ButtonColors(
    ground: c.fill,
    ink: c.textSubtle,
    loader: MarkColors.on(c, c.fill),
  );

  /// The tone's colours. The loader's lens is the button's ground; on
  /// `plum` and `coral` the mark takes its on-colour version.
  factory ButtonColors.of(AppButtonTone tone, AppColors c) => switch (tone) {
    AppButtonTone.primary => ButtonColors(
      ground: c.plum,
      ink: c.onPlum,
      loader: MarkColors.onPlum(c),
    ),
    AppButtonTone.accent => ButtonColors(
      ground: c.coral,
      ink: c.onCoral,
      loader: MarkColors.onCoral(c),
    ),
    AppButtonTone.secondary => ButtonColors(
      ground: c.fill,
      ink: c.text,
      loader: MarkColors.on(c, c.fill),
    ),
    AppButtonTone.ghost => ButtonColors(
      ground: Colors.transparent,
      ink: c.text,
      loader: MarkColors.on(c, c.bg),
    ),
    AppButtonTone.sunny => ButtonColors(
      ground: c.sunny,
      ink: c.onSunny,
      loader: MarkColors.on(c, c.sunny),
    ),
    AppButtonTone.danger => ButtonColors(
      ground: c.danger,
      ink: c.onDanger,
      loader: MarkColors.on(c, c.danger),
    ),
    AppButtonTone.dangerQuiet => ButtonColors(
      ground: c.fill,
      ink: c.danger,
      loader: MarkColors.on(c, c.fill),
    ),
    AppButtonTone.surface => ButtonColors(
      ground: c.surface,
      ink: c.text,
      loader: MarkColors.on(c, c.surface),
    ),
    AppButtonTone.onPlum => ButtonColors(
      ground: Colors.transparent,
      ink: c.onPlum,
      loader: MarkColors.onPlum(c),
    ),
    AppButtonTone.quiet => ButtonColors(
      ground: Colors.transparent,
      ink: c.textMuted,
      loader: MarkColors.on(c, c.bg),
    ),
  };

  final Color ground;
  final Color ink;
  final MarkColors loader;
}
