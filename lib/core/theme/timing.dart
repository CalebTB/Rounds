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

/// How long after Home's content first shows, on the first Home after a
/// first group, the tour's offer rises (tour-1, Motion 47), while "You're
/// in" is still up; the toast slides away under the offer's blur. Caleb,
/// Dec 18, 2026, after trying it on the simulator: 1.5 seconds after Home
/// shows, rather than once the whole toast and a beat had gone.
abstract final class TourOfferTiming {
  static const Duration afterHomeShows = Duration(milliseconds: 1500);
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

  /// How long a screen that has its own content waits for the events'
  /// covers before it shows without them (photos-2, C9 and Z1): well inside
  /// [giveUpAfter], so a slow cover never reads as a failed screen.
  static const Duration coversFor = Duration(seconds: 3);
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

/// How long the wish list's note waits after the last key before it saves
/// (screen build notes, set 9: the wish list saves as it is written, with
/// no Save button). Leaving the note saves it at once.
abstract final class WishTiming {
  static const Duration saveAfter = Duration(seconds: 1);
}

/// How long an emailed sign-in code lasts and when another can be asked
/// for (Sprint 4, decision 7), and how long "too many tries" waits when
/// Supabase names no wait (decision 8, as `MvpEmailLimit` counts down).
/// Supabase Auth's own settings (`otp_expiry`, the email's `max_frequency`)
/// must say the same.
abstract final class SignInTiming {
  static const Duration codeLasts = Duration(minutes: 10);
  static const Duration resendAfter = Duration(seconds: 60);
  static const Duration tooManyTriesWait = Duration(minutes: 2);

  /// How often a wait counts down on screen: "Try again in 1:54"
  /// (MvpEmailLimit), "You can ask for a new one in 0:24" (MvpCode). The
  /// boards count in whole seconds.
  static const Duration countdownTick = Duration(seconds: 1);
}

/// How long a sign-in waits for its CAPTCHA token, and how many challenges
/// it may open for one (Android fix, Dec 16, 2026). Turnstile's invisible
/// check usually answers in 3 to 5 seconds, but on a slow Android phone it
/// took 18 to 19 seconds, past the 10 a load gets, and once in a while
/// Cloudflare fails a first challenge outright (600010). Either way the
/// sign-in went without a token and Auth refused it. The wait covers every
/// try together.
abstract final class CaptchaTiming {
  static const Duration giveUpAfter = Duration(seconds: 30);
  static const int tries = 2;
}

/// How long the in-app push banner stays before it lifts away (Motion 9,
/// "Banner drops in, leaves at 3 s"), counted from when it starts to drop
/// in, and paused while touched, as a toast's is.
abstract final class PushBannerTiming {
  static const Duration showsFor = Duration(seconds: 3);
}

/// Consecutive chat messages from one person sit together as one run, the
/// name and time shown once, unless this long passed between two of them
/// (no board draws a run; Sprint 9).
abstract final class ChatTiming {
  static const Duration runBreak = Duration(minutes: 5);
}

/// How long a nudge lasts: the server takes one per person a day
/// (`send_nudge` for an event's nudges, `send_balance_nudge` for money),
/// and a nudged person reads "Nudged" until it has passed. The server's
/// functions must say the same.
abstract final class NudgeTiming {
  static const Duration onceIn = Duration(hours: 24);
}

/// How long the offline banner says "Back online" while the screen loads
/// again, before it leaves (OfflineBanner README, "It shows for 2 seconds
/// while the screen refreshes, then leaves").
abstract final class OfflineBannerTiming {
  static const Duration backOnlineFor = Duration(seconds: 2);
}

/// When the phone tries again to write the grey line for a thing just made
/// from a chat message, after the server couldn't be reached (Chat piece
/// 4, Decided: "the phone retries it"). About 8 minutes in all, inside the
/// 10 minutes `mark_made_from_message` allows after the thing was made.
abstract final class MadeLineTiming {
  static const List<Duration> retryAfter = [
    Duration(seconds: 3),
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
    Duration(minutes: 4),
  ];
}
