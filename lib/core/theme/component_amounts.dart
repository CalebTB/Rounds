import 'generated/app_spacing.dart';

/// The proportions and counts the component boards draw with, where no
/// token names them.
///
/// Hand-written, each named once with the board it comes from.
abstract final class ComponentAmounts {
  /// The switch knob sits this far inside its track on every side (Switch
  /// README, "an on-plum circle 4px smaller than the track"). This is the
  /// knob's shape, not a stroke.
  static const double switchKnobInset = 2;

  /// A disabled switch shows at this opacity (Switch README, "Disabled:
  /// half opacity").
  static const double switchDisabledOpacity = 0.5;

  /// A sheet is as tall as its content, up to this share of the screen
  /// (Sheet README, "up to nine tenths of the screen").
  static const double sheetMaxShare = 0.9;

  /// The empty and error states' message line is at most this many
  /// characters wide (EmptyState README, "at most about 30 characters
  /// wide"; EmptyState and ErrorState previews, `max-width: 30ch`).
  static const int messageMaxCharacters = 30;

  /// The skeleton's title blocks, as shares of the text column, row by row
  /// (Loading preview, `.r-sk.a` 58% and `.r-sk.d` 44%)…
  static const List<double> skeletonTitleWidths = [0.58, 0.44];

  /// …and its second-line blocks (`.r-sk.b` 36% and `.r-sk.e` 52%).
  static const List<double> skeletonDetailWidths = [0.36, 0.52];

  /// A step dot, and the gap between dots (MvpProfile and MvpGroup,
  /// `calc(var(--space-1) * 1.5)`). The current step is a `space-6` pill.
  static const double stepDot = AppSpacing.space1 * 1.5;

  /// The iPhone month wheel shows up to this many rows at once (the
  /// phone's own wheel shows five); fewer when a small phone at a large
  /// text size has no room for them.
  static const int wheelRows = 5;

  /// The shares of the width Month, Day and Year take side by side
  /// (MvpProfile, `grid-template-columns: 2fr 1fr 1.4fr`).
  static const List<double> birthdayColumns = [2, 1, 1.4];

  /// A row's trailing part (a chip, a small button) sits beside its words
  /// while it takes at most this share of the width they share, and goes
  /// under them past it. No board draws a row that full: at the largest
  /// text on a small phone, iPhone's own rows move the control under the
  /// words, and half leaves the words at least as much room as it.
  static const double rowEndMaxShare = 0.5;

  /// A toast's action sits beside its message while it takes at most this
  /// share of the width it shares with the message, and goes under the
  /// message past it, as at large text sizes. A third of that width is
  /// about a quarter of the whole toast, where Flutter's SnackBar moves its
  /// action (`actionOverflowThreshold`).
  static const double toastActionMaxShare = 1 / 3;

  /// A setup step's pinned main button takes at most this share of the
  /// room it shares with what scrolls above it; past that it goes after
  /// the content and scrolls with it. The boards pin it at the default
  /// text size; at the largest text on a small phone, or with the keyboard
  /// up, a button that tall would leave the fields no room.
  static const double pinnedActionMaxShare = 0.75;
}
