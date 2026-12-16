import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/whats_new/whats_new_providers.dart';
import 'after_home_gate.dart';
import 'after_home_show.dart';
import 'plain_start.dart';

/// Everything that may show once Home has arrived, one line each, in any
/// order: the gate puts them in line by `AfterHomeShow.order`. The tour's
/// offer (`tour-1`) joins here with one line and a lower order than
/// What's new's, so it goes first (Decided 7).
final afterHomeShowsProvider = Provider<List<AfterHomeShow>>(
  (ref) => [ref.watch(whatsNewShowProvider)],
);

/// The one after-Home gate, for the life of the app: one open, one show
/// at most. Home reads it as soon as it is built on a cold start, so the
/// gate watches the start from then on (`PlainStartWatch`).
final afterHomeGateProvider = Provider<AfterHomeGate>((ref) {
  final watch = PlainStartWatch(ref);
  ref.onDispose(watch.dispose);
  return AfterHomeGate(
    ref.watch(afterHomeShowsProvider),
    plainStart: () => watch.plain,
  );
});
