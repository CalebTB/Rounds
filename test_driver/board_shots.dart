// Saves each canvas screenshot integration_test/board_shots_test.dart
// takes to build/board_shots/<light|dark>/<board>.png on the Mac.
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final file = File('build/board_shots/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    return true;
  },
);
