import 'dart:async';

import 'package:rounds/features/plus/store/apple_notices.dart';

/// The server's side of a purchase. It holds every one it is handed, unless
/// [answers] has other answers to give first, or [slow] keeps it waiting.
class FakeAppleNotices implements AppleNotices {
  final sent = <String>[];
  final answers = <NoticeAnswer>[];

  /// The answer to one purchase, however often it is sent.
  final answerTo = <String, NoticeAnswer>{};

  /// While set, no answer comes until it completes.
  Completer<void>? slow;

  @override
  Future<NoticeAnswer> send(String signedTransaction) async {
    sent.add(signedTransaction);
    await slow?.future;
    if (answers.isNotEmpty) return answers.removeAt(0);
    return answerTo[signedTransaction] ?? NoticeAnswer.held;
  }
}
