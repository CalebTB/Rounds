import 'package:supabase_flutter/supabase_flutter.dart';

import 'bring_limits.dart';
import 'chat_limits.dart';
import 'chat_poll_limits.dart';
import 'event_limits.dart';
import 'limits_repository.dart';
import 'money_limits.dart';
import 'name_limits.dart';
import 'poll_limits.dart';
import 'santa_limits.dart';

/// Reads the limits from the `app_config` table.
class SupabaseLimitsRepository implements LimitsRepository {
  SupabaseLimitsRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'app_config';
  static const _firstNameKey = 'display_name_max_length';
  static const _groupNameKey = 'group_name_max_length';
  static const _circleNameKey = 'circle_name_max_length';
  static const _eventTitleKey = 'event_title_max_length';
  static const _placeNameKey = 'place_name_max_length';
  static const _addressKey = 'address_max_length';
  static const _eventNoteKey = 'event_note_max_length';
  static const _repeatEveryKey = 'repeat_every_max';
  static const _plusOnesKey = 'plus_ones_max';
  static const _minPeopleKey = 'secret_santa_min_people';
  static const _budgetMaxKey = 'secret_santa_budget_max_cents';
  static const _wishNoteKey = 'wish_note_max_length';
  static const _wishLinksKey = 'wish_links_max_count';
  static const _linkNameKey = 'wish_link_name_max_length';
  static const _linkUrlKey = 'wish_link_url_max_length';
  static const _pollMinDaysKey = 'poll_min_days';
  static const _pollMaxDaysKey = 'poll_max_days';
  static const _chatMessageKey = 'chat_message_max_length';
  static const _chatKeepDaysKey = 'chat_keep_days';
  static const _crewChatKeepDaysKey = 'crew_chat_keep_days';
  static const _pollChoicesKey = 'poll_choices_max_count';
  static const _pollChoiceKey = 'poll_choice_max_length';
  static const _expenseAmountKey = 'expense_amount_max_cents';
  static const _expenseNoteKey = 'expense_note_max_length';
  static const _payLinkKey = 'pay_link_max_length';
  static const _slotLabelKey = 'slot_label_max_length';
  static const _slotsMaxKey = 'slots_max_per_event';
  static const _birthdayNoteKey = 'birthday_note_max_length';

  @override
  Future<NameLimits> nameLimits() async {
    final values = await _read(const [
      _firstNameKey,
      _groupNameKey,
      _circleNameKey,
    ]);
    return NameLimits(
      firstName: _count(values, _firstNameKey),
      groupName: _count(values, _groupNameKey),
      circleName: _count(values, _circleNameKey),
    );
  }

  @override
  Future<EventLimits> eventLimits() async {
    final values = await _read(const [
      _eventTitleKey,
      _placeNameKey,
      _addressKey,
      _eventNoteKey,
      _repeatEveryKey,
      _plusOnesKey,
    ]);
    return EventLimits(
      title: _count(values, _eventTitleKey),
      placeName: _count(values, _placeNameKey),
      address: _count(values, _addressKey),
      note: _count(values, _eventNoteKey),
      repeatEveryMax: _count(values, _repeatEveryKey),
      plusOnesMax: _count(values, _plusOnesKey),
    );
  }

  @override
  Future<SantaLimits> santaLimits() async {
    final values = await _read(const [
      _minPeopleKey,
      _budgetMaxKey,
      _wishNoteKey,
      _wishLinksKey,
      _linkNameKey,
      _linkUrlKey,
    ]);
    return SantaLimits(
      minPeople: _count(values, _minPeopleKey),
      budgetMaxCents: _count(values, _budgetMaxKey),
      note: _count(values, _wishNoteKey),
      links: _count(values, _wishLinksKey),
      linkName: _count(values, _linkNameKey),
      linkUrl: _count(values, _linkUrlKey),
    );
  }

  @override
  Future<PollLimits> pollLimits() async {
    final values = await _read(const [_pollMinDaysKey, _pollMaxDaysKey]);
    return PollLimits(
      minDays: _count(values, _pollMinDaysKey),
      maxDays: _count(values, _pollMaxDaysKey),
    );
  }

  @override
  Future<ChatLimits> chatLimits() async {
    final values = await _read(const [_chatMessageKey, _chatKeepDaysKey]);
    return ChatLimits(
      messageMaxLength: _count(values, _chatMessageKey),
      keepDays: _count(values, _chatKeepDaysKey),
    );
  }

  @override
  Future<int> birthdayNoteMaxLength() async {
    final values = await _read(const [_birthdayNoteKey]);
    return _count(values, _birthdayNoteKey);
  }

  @override
  Future<int> crewChatKeepDays() async {
    final values = await _read(const [_crewChatKeepDaysKey]);
    return _count(values, _crewChatKeepDaysKey);
  }

  @override
  Future<ChatPollLimits> chatPollLimits() async {
    final values = await _read(const [_pollChoicesKey, _pollChoiceKey]);
    return ChatPollLimits(
      choicesMaxCount: _count(values, _pollChoicesKey),
      choiceMaxLength: _count(values, _pollChoiceKey),
    );
  }

  @override
  Future<MoneyLimits> moneyLimits() async {
    final values = await _read(const [
      _expenseAmountKey,
      _expenseNoteKey,
      _payLinkKey,
    ]);
    return MoneyLimits(
      amountMaxCents: _count(values, _expenseAmountKey),
      noteMaxLength: _count(values, _expenseNoteKey),
      payLinkMaxLength: _count(values, _payLinkKey),
    );
  }

  @override
  Future<BringLimits> bringLimits() async {
    final values = await _read(const [_slotLabelKey, _slotsMaxKey]);
    return BringLimits(
      labelMaxLength: _count(values, _slotLabelKey),
      maxPerEvent: _count(values, _slotsMaxKey),
    );
  }

  /// The values of [keys], by key.
  Future<Map<String, Object?>> _read(List<String> keys) async {
    final rows = await _client
        .from(_table)
        .select('key, value')
        .inFilter('key', keys);
    return {for (final row in rows) row['key'] as String: row['value']};
  }

  static int _count(Map<String, Object?> values, String key) {
    final value = values[key];
    if (value is num) return value.toInt();
    throw StateError('app_config has no number for $key');
  }
}
