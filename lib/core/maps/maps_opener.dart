import 'maps_app.dart';

/// Opens an address in the phone's maps apps (screen build notes, set 3:
/// "tapping the address or Directions opens the phone's standard chooser
/// with the maps apps installed … plus Copy address").
///
/// Android has a chooser of its own, so there [hasSystemChooser] is true
/// and the address goes to [openInChooser]. iPhone has none (decision 7),
/// so the event page lists [installedApps] in an action sheet of the
/// phone's own and opens the one picked with [openIn].
///
/// Features open maps through this and never through a package, so a test
/// puts a fake in its place and reads what would have been opened.
abstract interface class MapsOpener {
  /// Whether the phone shows its own chooser of maps apps: Android.
  bool get hasSystemChooser;

  /// The maps apps on this phone that can take an address, in
  /// [MapsApp]'s order. Apple Maps is always among them on iPhone.
  Future<List<MapsApp>> installedApps();

  /// Opens [address] in [app]: directions to it with [directions], or the
  /// place itself. True when it opened.
  Future<bool> openIn(MapsApp app, String address, {required bool directions});

  /// Hands [address] to the phone's own chooser of maps apps. True when
  /// something took it; false when nothing on the phone can show it.
  Future<bool> openInChooser(String address);
}
