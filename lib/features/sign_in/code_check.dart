import 'package:flutter/foundation.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Check your email's state: where the code stands, and when a new one
/// can be sent.
@immutable
class CodeCheck {
  const CodeCheck({
    required this.sentAt,
    this.status = CodeEntryStatus.entering,
    this.tooManyTries = false,
    this.waitUntil,
    this.sending = false,
  });

  /// When the last code went, by the `Clock`.
  final DateTime sentAt;

  /// Where the code stands, as `AppCodeEntry` draws it. `unavailable` is
  /// the expired code (MvpCodeExpired).
  final CodeEntryStatus status;

  /// Whether a `wrong` status is Supabase limiting the checks, not a code
  /// that didn't match: the line says to wait.
  final bool tooManyTries;

  /// Until when Supabase is limiting sends or checks, if it said so.
  final DateTime? waitUntil;

  /// Whether a new code is being sent.
  final bool sending;

  bool get expired => status == CodeEntryStatus.unavailable;

  /// When a new code can be asked for: a minute after the last (decision
  /// 7), or once Supabase's own wait is over, whichever is later.
  DateTime get resendAt {
    final after = sentAt.add(SignInTiming.resendAfter);
    final wait = waitUntil;
    return wait != null && wait.isAfter(after) ? wait : after;
  }

  CodeCheck _with({
    CodeEntryStatus? status,
    bool? tooManyTries,
    DateTime? waitUntil,
    bool? sending,
  }) => CodeCheck(
    sentAt: sentAt,
    status: status ?? this.status,
    tooManyTries: tooManyTries ?? this.tooManyTries,
    waitUntil: waitUntil ?? this.waitUntil,
    sending: sending ?? this.sending,
  );

  CodeCheck checking() =>
      _with(status: CodeEntryStatus.checking, tooManyTries: false);

  CodeCheck entering() =>
      _with(status: CodeEntryStatus.entering, tooManyTries: false);

  CodeCheck wrong() =>
      _with(status: CodeEntryStatus.wrong, tooManyTries: false);

  CodeCheck limitedUntil(DateTime until, {required bool fromCheck}) => _with(
    status: fromCheck ? CodeEntryStatus.wrong : null,
    tooManyTries: fromCheck ? true : null,
    waitUntil: until,
    sending: false,
  );

  CodeCheck expiredCode() => _with(status: CodeEntryStatus.unavailable);

  CodeCheck accepted() => _with(status: CodeEntryStatus.accepted);

  CodeCheck sendingNew() => _with(sending: true);

  CodeCheck notSending() => _with(sending: false);

  /// A new code has gone: start again, counting from [at].
  CodeCheck freshCode(DateTime at) => CodeCheck(sentAt: at);
}

/// What came of Send a new code.
enum ResendOutcome {
  /// A new code has gone: the screen clears the boxes for it.
  sent,

  /// It has to wait: the screen already counts down.
  waiting,

  /// The server couldn't be reached: a problem toast, with Retry.
  unreached,
}
