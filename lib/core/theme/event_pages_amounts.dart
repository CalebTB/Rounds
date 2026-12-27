import 'generated/app_spacing.dart';

/// The amounts an event's two pages and its Photos page are drawn with,
/// where no token names them (the "Rounds · Photos" canvas; Motion 60 ·
/// Details and Photos, Motion 54 · Photos arrive). Each is named once here
/// with its board.
///
/// Beside `PhotoAmounts`, and imported by its own path. Part B kept them in
/// its own folder, since it owned no file here; the close moved them.
abstract final class EventPagesAmounts {
  /// Past either end the pages follow the finger at a quarter of its way
  /// (Motion 60, "It gives a little at the ends", `* 0.25`).
  static const double endGive = 0.25;

  /// The heading has faded out by this much of its fold (Motion 60,
  /// `opacity: max(0, 1 - 1.4 * f)`).
  static const double headingFade = 1.4;

  /// The small name and the "+" show in the bar once the heading has
  /// folded this far (Motion 60, `f > 0.75`).
  static const double foldedPast = 0.75;

  /// The switch stays this far under the bar once the heading has folded
  /// away (V2PhotosScrolled, `padding-top: var(--space-1)`).
  static const double pinnedGap = AppSpacing.space1;

  /// The switch stays under the bar while it takes no more than this
  /// much of the page's height. No board draws the largest text on the
  /// smallest phone, where it would take more (photos-1 Part B, Decided).
  static const double switchStaysUnder = 0.25;

  /// The ring before "Photos · 29" while photos upload, across, and how
  /// thick it is (V2PhotosUploadingEvent, `width="16"` and
  /// `stroke-width="2.5"`)…
  static const double switchRing = 16;
  static const double switchRingStroke = 2.5;

  /// …and how much of its ink the part not filled yet keeps
  /// (`stroke-opacity="0.25"`).
  static const double switchRingRest = 0.25;

  /// The picture in a status card (V2PhotosFailed, `width="20"`).
  static const double statusIcon = 20;

  /// The least of the Adding card's bar that is filled, so a batch that
  /// has only just started shows it is moving (V2PhotosUploading).
  static const double barLeast = 0.06;

  /// How full a photo's ring is at each step of its way. Supabase's client
  /// reports the step and not the bytes, so the ring fills by step
  /// (photos-1 Part B, Decided): made smaller, on its way, up.
  static const double ringShrinking = 0.25;
  static const double ringUploading = 0.6;
  static const double ringLanded = 1;

  /// A new photo pops in from this scale (Motion 54, `scale(.6)`).
  static const double popFrom = 0.6;

  /// The most photos one event holds, to say it is full before trying
  /// (V2PhotosFull, "It holds 300 photos"). The server's
  /// `event_photos_max_count` has the last word.
  static const int eventHolds = 300;
}
