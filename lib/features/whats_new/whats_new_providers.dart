import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/after_home/after_home_show.dart';
import 'release_cards.dart';
import 'seen/whats_new_seen.dart';
import 'seen/whats_new_seen_store.dart';
import 'seen/whats_new_show.dart';
import 'whats_new_card.dart';
import 'whats_new_opener.dart';

/// Whether What's new may show after Home arrives: told by `main.dart`.
/// False until told, so an app started without it, as every test is, never
/// sees the preview, as with the launch's own checks (whats-new-1,
/// Builds 14).
final whatsNewOnProvider = Provider<bool>((ref) => false);

/// What opens the deck. A test puts a fake in its place.
final whatsNewOpenerProvider = Provider<WhatsNewOpener>(
  (ref) => const WhatsNewOpener(),
);

/// This build's cards (`currentRelease`), or null when it has none. A
/// test puts a release of its own in its place.
final whatsNewReleaseProvider = Provider<WhatsNewRelease?>(
  (ref) => currentRelease(),
);

/// Whether What's new is due on this open, and what records it as seen:
/// read before the first frame by `main.dart` (`readWhatsNewAtStart`).
/// Untold, as in every test, it is never due and remembers in memory only.
final whatsNewSeenProvider = Provider<WhatsNewSeen>(
  (ref) => WhatsNewSeen(store: MemoryWhatsNewSeenStore(), due: false),
);

/// What's new as a show of the after-Home gate.
final whatsNewShowProvider = Provider<AfterHomeShow>(
  (ref) => WhatsNewShow(
    on: ref.watch(whatsNewOnProvider),
    seen: ref.watch(whatsNewSeenProvider),
    release: ref.watch(whatsNewReleaseProvider),
    opener: ref.watch(whatsNewOpenerProvider),
  ),
);
