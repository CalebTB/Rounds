// The nudge voice repository's requests, against a stand-in for Supabase's
// REST API: Part A1's two functions, the voices by the names the server
// has, and which refusals mean the voice isn't this person's to set.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_repository.dart';
import 'package:rounds/features/nudge_voice/supabase_nudge_voice_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;
  late SupabaseNudgeVoiceRepository voices;

  setUp(() async {
    server = await FakePostgrest.start();
    voices = SupabaseNudgeVoiceRepository(server.client);
  });
  tearDown(() => server.stop());

  Matcher fails(NudgeVoiceFailureKind kind) =>
      throwsA(isA<NudgeVoiceFailure>().having((it) => it.kind, 'kind', kind));

  test('reads nudge_voice for the group', () async {
    final answers = {
      'standard': NudgeVoice.standard,
      'playful': NudgeVoice.playful,
      'dry': NudgeVoice.dry,
      // One a later version adds.
      'pirate': NudgeVoice.standard,
    };
    for (final MapEntry(key: name, value: voice) in answers.entries) {
      server.answer = (_) => (status: 200, body: name);
      expect(await voices.voice('g1'), voice, reason: name);
      expect(server.seen.last.target, 'rpc/nudge_voice');
      expect(server.seen.last.body, {'group_id': 'g1'});
    }
  });

  test('saves with set_nudge_voice', () async {
    server.answer = (_) => (status: 204, body: null);
    for (final voice in NudgeVoice.values) {
      await voices.setVoice('g1', voice);
      expect(server.seen.last.target, 'rpc/set_nudge_voice');
      expect(server.seen.last.body, {
        'group_id': 'g1',
        'voice': voice.serverName,
      });
    }
  });

  test('not the owner, no Rounds+ or no longer in the group: not theirs to '
      'set', () async {
    for (final code in ['RD001', 'RD006', 'RD021', 'RD105']) {
      server.answer = (_) => postgrestError(code);
      await expectLater(
        voices.setVoice('g1', NudgeVoice.dry),
        fails(NudgeVoiceFailureKind.notYours),
        reason: code,
      );
      await expectLater(
        voices.voice('g1'),
        fails(NudgeVoiceFailureKind.notYours),
        reason: code,
      );
    }
  });

  test('anything else failed', () async {
    for (final code in ['23514', '42501', 'PGRST301']) {
      server.answer = (_) => postgrestError(code);
      await expectLater(
        voices.setVoice('g1', NudgeVoice.dry),
        fails(NudgeVoiceFailureKind.failed),
        reason: code,
      );
    }
    server.answer = (_) => (status: 503, body: null);
    await expectLater(voices.voice('g1'), fails(NudgeVoiceFailureKind.failed));
  });
}
