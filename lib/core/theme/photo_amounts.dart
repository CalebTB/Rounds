import 'generated/app_spacing.dart';

/// The amounts the photo screens are drawn with, where no token names them
/// (the "Rounds · Photos" canvas; photos-1 and photos-2). Hand-written,
/// each named once with its board.
abstract final class PhotoAmounts {
  /// Photos in a row on an event's Photos page, in the album and on the
  /// locked page (V2PhotosAll, V2Album, V2PhotosLocked).
  static const int columns = 3;

  /// Photos in a row on the event chat's card (V2ChatPhotoCount).
  static const int chatCardColumns = 4;

  /// Between the photos of a Photos page, which run edge to edge with
  /// square corners (V2PhotosAll, `gap: calc(var(--space-1) * 0.75)`).
  static const double pageGap = AppSpacing.space1 * 0.75;

  /// How many squares a Photos page shows while it loads
  /// (V2PhotosLoading).
  static const int pageLoadingTiles = 15;

  /// The most photos picked at a time (photos-1, Builds 3; V2PhotosAdd,
  /// "Up to 20 at a time").
  static const int pickedAtOnce = 20;

  /// The ring that fills as a photo uploads, across its middle, and how
  /// thick it is (V2PhotosUploading, `r="15"` and `stroke-width="4"`).
  static const double uploadRing = 30;
  static const double uploadRingStroke = 4;

  /// How much of the ring's white the part not filled yet keeps
  /// (V2PhotosUploading, `stroke-opacity="0.35"`).
  static const double uploadRingRest = 0.35;

  /// The picture in the circle of a page with no photos, in points
  /// (V2PhotosEmpty, `width="28"`).
  static const double emptyIcon = 28;

  /// How much of an example photo shows behind the locked page's lock
  /// (V2PhotosLocked, `opacity: 0.75`).
  static const double lockedPhotoShown = 0.75;
}
