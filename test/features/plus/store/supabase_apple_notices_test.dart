// Handing a purchase to the `apple-notices` function (plus-1 Part S): what
// is sent, and what each answer in its README means for the phone.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/plus/store/apple_notices.dart';
import 'package:rounds/features/plus/store/supabase_apple_notices.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Functions implements FunctionsClient {
  final invoked = <(String, Object?)>[];
  Object? data;
  Object? error;
  bool silent = false;

  @override
  Future<FunctionResponse> invoke(
    String functionName, {
    Map<String, String>? headers,
    Object? body,
    Iterable<dynamic>? files,
    Map<String, dynamic>? queryParameters,
    HttpMethod method = HttpMethod.post,
    String? region,
    Future<void>? abortSignal,
  }) async {
    invoked.add((functionName, body));
    if (silent) return Completer<FunctionResponse>().future;
    final failure = error;
    if (failure != null) throw failure;
    return FunctionResponse(status: 200, data: data);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Functions functions;
  late SupabaseAppleNotices notices;

  setUp(() {
    functions = _Functions();
    notices = SupabaseAppleNotices(functions);
  });

  test('sends what Apple signed, and nothing else', () async {
    functions.data = {'status': 'recorded'};
    await notices.send('a.b.c');
    expect(functions.invoked.single.$1, 'apple-notices');
    expect(functions.invoked.single.$2, {'signedTransaction': 'a.b.c'});
  });

  for (final (status, answer) in [
    ('recorded', NoticeAnswer.held),
    ('stale', NoticeAnswer.held),
    ('noted', NoticeAnswer.noted),
    ('unknown_token', NoticeAnswer.notPlaced),
    ('unknown_product', NoticeAnswer.notPlaced),
    ('ignored', NoticeAnswer.notPlaced),
    ('something new', NoticeAnswer.unreached),
  ]) {
    test('"$status" is ${answer.name}', () async {
      functions.data = {'status': status};
      expect(await notices.send('a.b.c'), answer);
    });
  }

  test("an answer that can't be read is no answer", () async {
    functions.data = 'ok';
    expect(await notices.send('a.b.c'), NoticeAnswer.unreached);
  });

  test('only a 400 is a refusal for good', () async {
    for (final (status, answer) in [
      (400, NoticeAnswer.refused),
      (404, NoticeAnswer.unreached),
      (429, NoticeAnswer.unreached),
      (503, NoticeAnswer.unreached),
    ]) {
      functions.error = FunctionsHttpException(status: status);
      expect(await notices.send('a.b.c'), answer, reason: '$status');
    }
  });

  test('no connection is no answer', () async {
    functions.error = Exception('offline');
    expect(await notices.send('a.b.c'), NoticeAnswer.unreached);
  });

  testWidgets("a server that never answers isn't waited on for ever", (
    tester,
  ) async {
    functions.silent = true;
    NoticeAnswer? answer;
    unawaited(notices.send('a.b.c').then((said) => answer = said));
    await tester.pump(const Duration(seconds: 9));
    expect(answer, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(answer, NoticeAnswer.unreached);
  });
}
