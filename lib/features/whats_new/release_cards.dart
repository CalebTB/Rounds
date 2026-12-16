import 'whats_new_card.dart';

// Part C writes the release here, as two declarations at the top:
//
//   const whatsNewVersion = '1.6.0';
//
// on one line, exactly so, which the release check (Part D,
// `scripts/release.py`) reads and compares with `pubspec.yaml`; and the
// release itself, made with that version. Release prep replaces both, and
// the last release's card strings and pictures, with the new set
// (whats-new-1, Decided 16).

/// This build's What's new, or null while the app has no cards for any
/// version (a dev build between releases), so nothing shows and the
/// Settings row hides. Part C fills it.
WhatsNewRelease? currentRelease() => null;
