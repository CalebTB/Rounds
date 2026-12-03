/// The phone's own way to subscribe to a calendar by its link: a
/// `webcal://` address, which iPhone answers with its subscribe prompt
/// and Android hands to whichever calendar app takes it (Calendar feed,
/// "Add to Apple Calendar"; Sprint 11).
///
/// `LinkOpener` opens only web links on purpose (Sprint 3), so a feed's
/// subscription goes through this instead. Features subscribe through this
/// and never through a package, so a test puts a fake in its place.
abstract interface class CalendarSubscriber {
  /// Offers the phone [webcal], a `webcal://` link. True when the phone
  /// took it; false when it couldn't, and the screen says so.
  Future<bool> subscribe(Uri webcal);
}
