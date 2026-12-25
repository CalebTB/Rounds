import 'dart:async';

import 'package:rounds/core/config/bring_limits.dart';
import 'package:rounds/core/config/chat_limits.dart';
import 'package:rounds/core/config/chat_poll_limits.dart';
import 'package:rounds/core/config/event_limits.dart';
import 'package:rounds/core/config/limits_repository.dart';
import 'package:rounds/core/config/money_limits.dart';
import 'package:rounds/core/config/name_limits.dart';
import 'package:rounds/core/config/poll_limits.dart';
import 'package:rounds/core/config/santa_limits.dart';

/// The event limits `app_config` has (Sprint 2, decision 16; Sprint 5's
/// repeat and guest limits).
const fakeEventLimits = EventLimits(
  title: 60,
  placeName: 60,
  address: 200,
  note: 500,
  repeatEveryMax: 12,
  plusOnesMax: 5,
);

/// The Secret Santa limits `app_config` has (Sprint 3 note, decision 6).
const fakeSantaLimits = SantaLimits(
  minPeople: 3,
  budgetMaxCents: 100000,
  note: 500,
  links: 10,
  linkName: 60,
  linkUrl: 2000,
);

/// A date poll's limits as `app_config` has them (Sprint 7): 2 to 5 days.
const fakePollLimits = PollLimits(minDays: 2, maxDays: 5);

/// Chat's limits as `app_config` has them (Sprint 9): 1000 characters, and
/// cleared 7 days after the event.
const fakeChatLimits = ChatLimits(messageMaxLength: 1000, keepDays: 7);

/// How long a crew chat's message is kept, as `app_config` has it (Chat
/// piece 2): a year.
const fakeCrewChatKeepDays = 365;

/// Money's limits as `app_config` has them (Sprint 10): $10,000, what it
/// was for 60 characters, a pay link 100.
const fakeMoneyLimits = MoneyLimits(
  amountMaxCents: 1000000,
  noteMaxLength: 60,
  payLinkMaxLength: 100,
);

/// A birthday card note's most characters, as `app_config` has it
/// (bday-1, Decided 5).
const fakeBirthdayNoteMaxLength = 200;

/// The bring list's limits as `app_config` has them (Sprint 12): a thing
/// 40 characters, 30 things a list.
const fakeBringLimits = BringLimits(labelMaxLength: 40, maxPerEvent: 30);

/// A chat poll's limits as `app_config` has them (Chat piece 2): 6 choices,
/// each 40 characters.
const fakeChatPollLimits = ChatPollLimits(
  choicesMaxCount: 6,
  choiceMaxLength: 40,
);

/// The limits, as `app_config` has them: names 40 and 40,
/// [fakeEventLimits] and [fakeSantaLimits]. With [error] set reading them
/// fails; while [hold] is set it waits on it.
class FakeLimitsRepository implements LimitsRepository {
  FakeLimitsRepository({
    this.limits = const NameLimits(
      firstName: 40,
      groupName: 40,
      circleName: 40,
    ),
    this.events = fakeEventLimits,
    this.santa = fakeSantaLimits,
    this.polls = fakePollLimits,
    this.chat = fakeChatLimits,
    this.crewChatKeep = fakeCrewChatKeepDays,
    this.money = fakeMoneyLimits,
    this.bring = fakeBringLimits,
    this.chatPolls = fakeChatPollLimits,
    this.birthdayNote = fakeBirthdayNoteMaxLength,
  });

  NameLimits limits;
  EventLimits events;
  SantaLimits santa;
  PollLimits polls;
  ChatLimits chat;
  int crewChatKeep;
  MoneyLimits money;
  BringLimits bring;
  ChatPollLimits chatPolls;
  int birthdayNote;
  Object? error;
  Completer<void>? hold;
  int reads = 0;
  int eventReads = 0;
  int santaReads = 0;
  int pollReads = 0;
  int chatReads = 0;
  int crewChatReads = 0;
  int moneyReads = 0;
  int birthdayNoteReads = 0;

  @override
  Future<NameLimits> nameLimits() async {
    reads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return limits;
  }

  @override
  Future<EventLimits> eventLimits() async {
    eventReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return events;
  }

  @override
  Future<SantaLimits> santaLimits() async {
    santaReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return santa;
  }

  @override
  Future<PollLimits> pollLimits() async {
    pollReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return polls;
  }

  @override
  Future<ChatLimits> chatLimits() async {
    chatReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return chat;
  }

  @override
  Future<int> birthdayNoteMaxLength() async {
    birthdayNoteReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return birthdayNote;
  }

  @override
  Future<int> crewChatKeepDays() async {
    crewChatReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return crewChatKeep;
  }

  @override
  Future<MoneyLimits> moneyLimits() async {
    moneyReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return money;
  }

  @override
  Future<ChatPollLimits> chatPollLimits() async {
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return chatPolls;
  }

  @override
  Future<BringLimits> bringLimits() async {
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return bring;
  }
}
