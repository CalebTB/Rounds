/// How long things stay or wait. The duration tokens time motion only, so
/// these are hand-written, each from the README that sets it.
library;

/// How long a toast stays (Toast README): a confirm 3 seconds, anything
/// with an action 5 seconds, paused while touched. A problem stays until
/// it is dismissed or retried.
abstract final class ToastTiming {
  static const int confirmSeconds = 3;
  static const int actionSeconds = 5;
}

/// How long a screen waits before it shows that it is loading (Loading
/// README, "Under 300ms, show nothing. A flash of loader is worse than a
/// short wait.").
abstract final class LoadingTiming {
  static const Duration quietFor = Duration(milliseconds: 300);

  /// How long a load runs before the screen says it failed (Loading README,
  /// "After 10 seconds of loading, switch to the error state with a way to
  /// retry.").
  static const Duration giveUpAfter = Duration(seconds: 10);
}

/// How long Copy stays "Copied" before it quietly resets (Motion 12 · Copy
/// invite link, the board's `later(..., 1600)`).
abstract final class CopyTiming {
  static const Duration copiedFor = Duration(milliseconds: 1600);
}

/// How often the hidden match card wiggles to invite a tap, until it has
/// been revealed once (Motion 8 · Secret Santa reveal, "Card wiggles to
/// invite a tap, every 4 s"). The wiggle itself runs `durationSlow`; this
/// is the whole round, wait and wiggle.
abstract final class MatchTiming {
  static const Duration wiggleEvery = Duration(seconds: 4);
}
