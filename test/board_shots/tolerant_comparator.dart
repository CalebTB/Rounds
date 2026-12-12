import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compares a golden as [LocalFileComparator] does, but lets through a
/// difference of at most [tolerance] of the pixels: a new Flutter can move
/// the edge of a letter or a curve by a pixel without the screen changing.
/// A changed word, colour, space or layout moves far more than that.
class TolerantComparator extends LocalFileComparator {
  TolerantComparator(super.testFile, {this.tolerance = 0.005});

  /// The share of pixels, 0 to 1, that may differ.
  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
