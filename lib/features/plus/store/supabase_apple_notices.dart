import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/timing.dart';
import 'apple_notices.dart';

/// The `apple-notices` server function. Its `README.md` lists every answer.
class SupabaseAppleNotices implements AppleNotices {
  const SupabaseAppleNotices(this._functions);

  final FunctionsClient _functions;

  static const _function = 'apple-notices';

  @override
  Future<NoticeAnswer> send(String signedTransaction) async {
    try {
      final response = await _functions
          .invoke(_function, body: {'signedTransaction': signedTransaction})
          .timeout(LoadingTiming.giveUpAfter);
      return answerOf(response.data);
    } on FunctionException catch (error) {
      return error.status == _badRequest
          ? NoticeAnswer.refused
          : NoticeAnswer.unreached;
    } on Exception {
      return NoticeAnswer.unreached;
    }
  }

  /// `bad_request`, `not_apple` and `wrong_app` all come as this. Any other
  /// refusal is the server's trouble, not the purchase's.
  static const _badRequest = 400;

  /// What the function's 200 [answer] means. One it doesn't know counts as
  /// no answer, so the purchase isn't finished with Apple by mistake.
  static NoticeAnswer answerOf(Object? answer) => switch (answer) {
    {'status': 'recorded' || 'stale'} => NoticeAnswer.held,
    {'status': 'noted'} => NoticeAnswer.noted,
    {'status': 'unknown_token' || 'unknown_product' || 'ignored'} =>
      NoticeAnswer.notPlaced,
    _ => NoticeAnswer.unreached,
  };
}
