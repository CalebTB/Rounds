import 'package:rounds/core/maps/maps_app.dart';
import 'package:rounds/core/maps/maps_opener.dart';

/// The phone's maps apps in a test: an iPhone with [installed] by default,
/// or an Android phone with its own chooser when [hasSystemChooser]. It
/// records what would have opened, and opens it unless [opens] is false.
class FakeMapsOpener implements MapsOpener {
  FakeMapsOpener({
    this.hasSystemChooser = false,
    this.installed = const [MapsApp.appleMaps],
  });

  @override
  bool hasSystemChooser;
  List<MapsApp> installed;
  bool opens = true;

  final opened = <({MapsApp app, String address, bool directions})>[];
  final chooser = <String>[];

  @override
  Future<List<MapsApp>> installedApps() async =>
      hasSystemChooser ? const [] : installed;

  @override
  Future<bool> openIn(
    MapsApp app,
    String address, {
    required bool directions,
  }) async {
    opened.add((app: app, address: address, directions: directions));
    return opens;
  }

  @override
  Future<bool> openInChooser(String address) async {
    chooser.add(address);
    return opens;
  }
}
