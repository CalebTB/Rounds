import 'package:flutter_riverpod/flutter_riverpod.dart';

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
