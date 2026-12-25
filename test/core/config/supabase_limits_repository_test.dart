import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/chat_limits.dart';
import 'package:rounds/core/config/chat_poll_limits.dart';
import 'package:rounds/core/config/event_limits.dart';
import 'package:rounds/core/config/money_limits.dart';
import 'package:rounds/core/config/name_limits.dart';
import 'package:rounds/core/config/supabase_limits_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;

  setUp(() async => server = await FakePostgrest.start());
  tearDown(() => server.stop());

  test('reads the three name limits from app_config', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'display_name_max_length', 'value': 40},
        {'key': 'group_name_max_length', 'value': 32},
        {'key': 'circle_name_max_length', 'value': 24},
      ],
    );

    final limits = await SupabaseLimitsRepository(server.client).nameLimits();

    expect(
      limits,
      const NameLimits(firstName: 40, groupName: 32, circleName: 24),
    );
    final request = server.seen.single;
    expect(request.target, 'app_config');
    expect(request.query['select'], 'key,value');
    expect(
      request.query['key'],
      'in.("display_name_max_length","group_name_max_length",'
      '"circle_name_max_length")',
    );
  });

  test('a missing limit is an error, never a number made up here', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'display_name_max_length', 'value': 40},
      ],
    );
    await expectLater(
      SupabaseLimitsRepository(server.client).nameLimits(),
      throwsStateError,
    );
  });

  test('reads the six event limits from app_config', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'event_title_max_length', 'value': 60},
        {'key': 'place_name_max_length', 'value': 61},
        {'key': 'address_max_length', 'value': 200},
        {'key': 'event_note_max_length', 'value': 500},
        {'key': 'repeat_every_max', 'value': 12},
        {'key': 'plus_ones_max', 'value': 5},
      ],
    );

    final limits = await SupabaseLimitsRepository(server.client).eventLimits();

    expect(
      limits,
      const EventLimits(
        title: 60,
        placeName: 61,
        address: 200,
        note: 500,
        repeatEveryMax: 12,
        plusOnesMax: 5,
      ),
    );
    final request = server.seen.single;
    expect(request.target, 'app_config');
    expect(request.query['select'], 'key,value');
    expect(
      request.query['key'],
      'in.("event_title_max_length","place_name_max_length",'
      '"address_max_length","event_note_max_length",'
      '"repeat_every_max","plus_ones_max")',
    );
  });

  test('a missing event limit is an error, never a number made up '
      'here', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'event_title_max_length', 'value': 60},
        {'key': 'place_name_max_length', 'value': 60},
        {'key': 'address_max_length', 'value': 200},
        {'key': 'event_note_max_length', 'value': 500},
        {'key': 'repeat_every_max', 'value': 12},
      ],
    );
    await expectLater(
      SupabaseLimitsRepository(server.client).eventLimits(),
      throwsStateError,
    );
  });

  test('reads chat\'s two limits from app_config (Sprint 9)', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'chat_message_max_length', 'value': 1000},
        {'key': 'chat_keep_days', 'value': 7},
      ],
    );

    final limits = await SupabaseLimitsRepository(server.client).chatLimits();

    expect(limits, const ChatLimits(messageMaxLength: 1000, keepDays: 7));
    expect(
      server.seen.single.query['key'],
      'in.("chat_message_max_length","chat_keep_days")',
    );
  });

  test('reads how long a crew chat keeps a message from app_config (Chat '
      'piece 2)', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'crew_chat_keep_days', 'value': 365},
      ],
    );

    final days = await SupabaseLimitsRepository(
      server.client,
    ).crewChatKeepDays();

    expect(days, 365);
    expect(server.seen.single.query['key'], 'in.("crew_chat_keep_days")');
  });

  test('reads a birthday note\'s most characters from app_config '
      '(bday-1)', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'birthday_note_max_length', 'value': 200},
      ],
    );

    final most = await SupabaseLimitsRepository(
      server.client,
    ).birthdayNoteMaxLength();

    expect(most, 200);
    expect(server.seen.single.query['key'], 'in.("birthday_note_max_length")');
  });

  test(
    'reads a chat poll\'s two limits from app_config (Chat piece 2)',
    () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'key': 'poll_choices_max_count', 'value': 6},
          {'key': 'poll_choice_max_length', 'value': 40},
        ],
      );

      final limits = await SupabaseLimitsRepository(
        server.client,
      ).chatPollLimits();

      expect(
        limits,
        const ChatPollLimits(choicesMaxCount: 6, choiceMaxLength: 40),
      );
      expect(
        server.seen.single.query['key'],
        'in.("poll_choices_max_count","poll_choice_max_length")',
      );
    },
  );

  test('reads money\'s three limits from app_config (Sprint 10)', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'expense_amount_max_cents', 'value': 1000000},
        {'key': 'expense_note_max_length', 'value': 60},
        {'key': 'pay_link_max_length', 'value': 100},
      ],
    );

    final limits = await SupabaseLimitsRepository(server.client).moneyLimits();

    expect(
      limits,
      const MoneyLimits(
        amountMaxCents: 1000000,
        noteMaxLength: 60,
        payLinkMaxLength: 100,
      ),
    );
    expect(
      server.seen.single.query['key'],
      'in.("expense_amount_max_cents","expense_note_max_length",'
      '"pay_link_max_length")',
    );
  });
}
