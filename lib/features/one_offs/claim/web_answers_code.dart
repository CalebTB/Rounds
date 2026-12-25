import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/timing.dart';
import '../my_one_offs.dart';
import '../one_offs_failure.dart';
import '../one_offs_providers.dart';

/// What sending a code for "Answered an invite on the web?" came to.
enum WebCodeSent { sent, invalidEmail, tooManyCodes, unreachable }

/// What checking that code came to.
sealed class WebCodeChecked {
  const WebCodeChecked();
}

/// The code was right: [count] events came over (0 when the email had
/// none). They are in the group selector.
class WebAnswersClaimed extends WebCodeChecked {
  const WebAnswersClaimed(this.count);

  final int count;
}

/// Wrong, expired or used, alike (Part A's decision A5).
class WebCodeWrong extends WebCodeChecked {
  const WebCodeWrong();
}

/// Too many tries for now (RD047).
class WebCodeTooMany extends WebCodeChecked {
  const WebCodeTooMany();
}

/// The server couldn't be reached.
class WebCodeUnreached extends WebCodeChecked {
  const WebCodeUnreached();
}

/// "Answered an invite on the web?" (Sprint 18, Builds line 10): for
/// someone signed in with another address than the one they kept their
/// answer with on the guest page, such as Apple's Hide My Email. A code
/// goes to the page's email (the `guest` function's `account_code`), and
/// once it checks out, that email's answers become theirs
/// (`claim_web_answers_with_code`).
class WebAnswersCode {
  const WebAnswersCode(this._ref);

  final Ref _ref;

  Future<WebCodeSent> send(String email) async {
    try {
      await _ref
          .read(oneOffsRepositoryProvider)
          .sendWebAnswersCode(email.trim())
          .timeout(LoadingTiming.giveUpAfter);
      return WebCodeSent.sent;
    } on OneOffsFailure catch (failure) {
      return switch (failure.problem) {
        OneOffsProblem.refused => WebCodeSent.invalidEmail,
        OneOffsProblem.tooManyCodes => WebCodeSent.tooManyCodes,
        _ => WebCodeSent.unreachable,
      };
    } catch (_) {
      return WebCodeSent.unreachable;
    }
  }

  /// Checks [code] for [email]. What came over is read again into the
  /// group selector.
  Future<WebCodeChecked> check(String email, String code) async {
    try {
      final claimed = await _ref
          .read(oneOffsRepositoryProvider)
          .claimWebAnswersWithCode(email: email.trim(), code: code)
          .timeout(LoadingTiming.giveUpAfter);
      if (claimed.isNotEmpty) _ref.invalidate(myOneOffsProvider);
      return WebAnswersClaimed(claimed.length);
    } on OneOffsFailure catch (failure) {
      return switch (failure.problem) {
        OneOffsProblem.wrongCode ||
        OneOffsProblem.refused => const WebCodeWrong(),
        OneOffsProblem.tooManyCodes => const WebCodeTooMany(),
        _ => const WebCodeUnreached(),
      };
    } catch (_) {
      return const WebCodeUnreached();
    }
  }
}

final webAnswersCodeProvider = Provider<WebAnswersCode>(WebAnswersCode.new);
