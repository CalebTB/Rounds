import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

/// The amounts Search piece 1 works with, where no token names them
/// (V2SearchEmpty to V2SearchPlace, Motion 76 · Search opens).
///
/// Hand-written, each named once with the board it comes from.
abstract final class SearchAmounts {
  /// Search starts at this many letters (plan, Decided 15: "from the
  /// second letter").
  static const int lettersToSearch = 2;

  /// How many of each kind show before "Show all" (plan, Decided 15).
  static const int shownOfEach = 3;

  /// How long typing rests before a search goes out (Motion 76 build
  /// notes: "Results wait for a short pause").
  static const Duration typingPause = Duration(milliseconds: 300);

  /// From this text size up, the page stacks: Cancel goes over the field
  /// and a found event loses its date tile, as V2SearchLarge draws it at
  /// the largest size. The boards draw the two ends; the step between is
  /// the phone's third accessibility size, where a tile and two lines of
  /// words stop fitting side by side.
  static const double stackedFromTextScale = 2;

  /// The icon in each circle before typing and on a place's row, in points
  /// (V2SearchEmpty, V2SearchResults, `<svg width="20">` in an `avatar-md`
  /// circle).
  static const double kindIcon = 20;

  /// The x in the field's round Clear, in points (V2SearchTyping,
  /// `<svg width="12">`).
  static const double clearIcon = 12;

  /// The glass in the circle over "Nothing for", in points
  /// (V2SearchNothing, `<svg width="28">` in an `avatar-lg` circle).
  static const double nothingIcon = 28;

  /// The space over the nothing found and didn't load words
  /// (V2SearchNothing, V2SearchFailed, `calc(var(--space-8) * 2)`).
  static const double nothingTop = AppSpacing.space8 * 2;

  /// The space over the offline words, under the banner (V2SearchOffline,
  /// `calc(var(--space-8) * 1.5)`).
  static const double offlineTop = AppSpacing.space8 * 1.5;

  /// A found message shows this many lines of its words (V2SearchResults,
  /// `-webkit-line-clamp: 2`).
  static const int messageLines = 2;

  /// A date tile's grey shape while results load: `date-tile` wide and a
  /// step taller (V2SearchLoading, `height: calc(var(--date-tile) +
  /// var(--space-1))`).
  static const double loadingTileHeight = AppSizes.dateTile + AppSpacing.space1;

  /// The two grey lines of a loading row, in points and as a share of the
  /// row's width (V2SearchLoading, `height: 16px; width: 52%` and
  /// `height: 12px; width: 74%`).
  static const double loadingTitleHeight = 16;
  static const double loadingTitleWidth = 0.52;
  static const double loadingLineHeight = 12;
  static const double loadingLineWidth = 0.74;

  /// The grey rows under each heading while results load (V2SearchLoading
  /// draws two events and three messages).
  static const int loadingEvents = 2;
  static const int loadingMessages = 3;

  /// The arrow in the round button that takes a chat a result opened to
  /// its newest messages (V2SearchFoundCrew: a 20 point arrow).
  static const double toNewestIcon = 20;
}
