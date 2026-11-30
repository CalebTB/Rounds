import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'maps_app.dart';
import 'maps_opener.dart';

/// Opens addresses in the phone's maps apps through `url_launcher`, which
/// the app already has (decision 7):
///
/// - on iPhone, each app by its own address: Apple Maps by its web
///   address, which every iPhone opens in Maps, and Google Maps
///   (`comgooglemaps://`) and Waze (`waze://`) when [canLaunch] finds them,
///   which needs both schemes in Info.plist's
///   `LSApplicationQueriesSchemes`.
/// - on Android, a `geo:` address, which Android hands to the person's
///   maps app, or shows its own chooser when there are several and none is
///   picked. Finding one needs the `geo` query in the manifest.
class PhoneMapsOpener implements MapsOpener {
  const PhoneMapsOpener({
    this.launch = _launch,
    this.canLaunch = canLaunchUrl,
    this.platform,
  });

  /// What hands an address to the phone; a test passes its own.
  final Future<bool> Function(Uri address) launch;

  /// Whether an app on the phone takes an address; a test passes its own.
  final Future<bool> Function(Uri address) canLaunch;

  /// The phone's platform; null for the one the app runs on.
  final TargetPlatform? platform;

  static Future<bool> _launch(Uri address) =>
      launchUrl(address, mode: LaunchMode.externalApplication);

  @override
  bool get hasSystemChooser =>
      (platform ?? defaultTargetPlatform) == TargetPlatform.android;

  /// An address each app answers to, only to ask whether it is there.
  static final _probes = {
    MapsApp.googleMaps: Uri.parse('comgooglemaps://'),
    MapsApp.waze: Uri.parse('waze://'),
  };

  @override
  Future<List<MapsApp>> installedApps() async {
    if (hasSystemChooser) return const [];
    final found = <MapsApp>[MapsApp.appleMaps];
    for (final entry in _probes.entries) {
      if (await _safely(() => canLaunch(entry.value))) found.add(entry.key);
    }
    return found;
  }

  @override
  Future<bool> openIn(
    MapsApp app,
    String address, {
    required bool directions,
  }) => _safely(() => launch(addressIn(app, address, directions: directions)));

  @override
  Future<bool> openInChooser(String address) => _safely(
    () => launch(Uri.parse('geo:0,0?q=${Uri.encodeComponent(address)}')),
  );

  /// [address] as [app] reads it: directions to it, or the place.
  static Uri addressIn(
    MapsApp app,
    String address, {
    required bool directions,
  }) {
    final q = Uri.encodeComponent(address);
    return switch (app) {
      MapsApp.appleMaps => Uri.parse(
        'https://maps.apple.com/?${directions ? 'daddr' : 'q'}=$q',
      ),
      MapsApp.googleMaps => Uri.parse(
        directions ? 'comgooglemaps://?daddr=$q' : 'comgooglemaps://?q=$q',
      ),
      MapsApp.waze => Uri.parse(
        directions ? 'waze://?q=$q&navigate=yes' : 'waze://?q=$q',
      ),
    };
  }

  static Future<bool> _safely(Future<bool> Function() ask) async {
    try {
      return await ask();
    } on Exception {
      return false;
    }
  }
}
