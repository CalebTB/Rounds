import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_send_button.dart';
import 'package:rounds/features/chat_cards/chat_cards_repository.dart';
import 'package:rounds/features/chat_plan/plan_hold.dart';
import 'package:rounds/features/chat_plan/plan_starter.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_chat_outbox.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_chat_thread_copies.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_event_photos.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_chat_poll_repository.dart';
import '../../support/fake_headcount_repository.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_photos.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_time_zone.dart';
import '../../support/memory_group_plus.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];

/// The phone's zone for chat's tests: Central.
const zone = FakeTimeZone.central;

/// A time on a day in Central.
DateTime central(int month, int day, int hour, [int minute = 0]) =>
    zone.momentAt(CalendarDay(2026, month, day), ClockTime(hour, minute));

/// Noon on Sat, Nov 28 in Central: the tests' "now".
final noonInCentral = central(11, 28, 12);

/// One group, "The Usuals", Sam its owner, with [members] (all seven test
/// people unless given), [me] signed in on this phone, and its events and
/// chats on fakes, the phone in Central at noon on Nov 28.
class ChatWorld {
  ChatWorld(TestPerson me, {List<TestPerson>? members, FakeIdMaker? ids})
    : auth = FakeAuth.signedInAs(me),
      clock = FakeClock(noonInCentral),
      ids = ids ?? FakeIdMaker(['client-a', 'client-b', 'client-c']) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock);
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in members ?? testPeople) person.id],
    );
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
      zone: zone,
    );
    chat = FakeChatRepository(
      caller: () => auth.current?.id,
      now: () => clock.now().toUtc(),
    );
    chatPolls = FakeChatPollRepository(
      chat: chat,
      caller: () => auth.current?.id,
      now: () => clock.now().toUtc(),
    );
    headcounts = FakeHeadcountRepository(
      chat: chat,
      events: events,
      caller: () => auth.current?.id,
      now: () => clock.now().toUtc(),
    );
  }

  final FakeAuth auth;
  final FakeClock clock;
  final FakeIdMaker ids;
  late final FakeCrewRepository crew;
  late final String groupId;
  late final FakeEventsRepository events;
  late final FakeChatRepository chat;

  /// The crew chat's headcounts (Chat piece 2, Part D).
  late final FakeHeadcountRepository headcounts;

  /// The chats' polls (Chat piece 2, Part E).
  late final FakeChatPollRepository chatPolls;
  final outbox = FakeChatOutbox();
  final online = FakeOnlineStatus();
  final copies = FakeChatThreadCopies();
  final limits = FakeLimitsRepository();

  /// What the group has (limits-1): no Rounds+, unless a test says so.
  final groupLimits = FakeGroupLimitsRepository();

  /// The events' photos (photos-1): none, unless a test adds some.
  final eventPhotos = FakeEventPhotos();

  /// The phone's photo picker, when a test chooses photos.
  FakePhotoPicker? picker;

  /// The picture each photo's link shows, when a shot draws real ones.
  ImageProvider Function(Uri link)? photoImages;

  /// What the phone remembers of each group's Rounds+: nothing, unless a
  /// test says so.
  final groupPlus = MemoryGroupPlus();

  /// Which of the hold menu's plan actions are offered (Chat piece 4):
  /// all four, as once every part of the piece is in, so the menus look
  /// the same before and after the piece's parts are joined.
  bool Function(PlanAction action) planReady = (_) => true;

  /// Chat piece 5's card read, when a test needs its own; otherwise the
  /// harness's, which reads the cards from [events].
  ChatCardsRepository? chatCards;

  /// More of the app's parts on fakes, for a test that needs them.
  List<Override> overrides = [];

  /// The phone's push service, when a test needs pushes to arrive; none
  /// otherwise, as before Firebase.
  FakePushMessages? pushes;

  /// From now on the chat server is out of reach while the phone is
  /// offline, as it is for a real phone: every read and write fails as a
  /// dropped connection does, and nothing is heard live.
  void serverFollowsConnection() => chat.reachable = () => online.online;

  /// Friendsgiving, Jordan's, Sat, Nov 28 at 5 PM in Central.
  String friendsgiving({
    String? id,
    String title = 'Friendsgiving',
    bool cancelled = false,
  }) => events.addEvent(
    id: id ?? 'friendsgiving',
    groupId: groupId,
    creatorId: jordan.id,
    title: title,
    start: StartsAt(central(11, 28, 17)),
    cancelled: cancelled,
    dayZone: zone,
  );

  /// [author]'s message in [eventId]'s chat at [at].
  ChatMessage say(
    String eventId,
    TestPerson author,
    String body,
    DateTime at, {
    String? id,
  }) => chat.addText(
    eventId,
    authorId: author.id,
    body: body,
    sentAt: at,
    id: id,
  );

  /// Opens the app on [phone] at [textScale], on Home.
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    limits: limits,
    groupLimits: groupLimits,
    groupPlus: groupPlus,
    eventPhotos: eventPhotos,
    photoPicker: picker,
    photoImages: photoImages,
    chat: chat,
    headcounts: headcounts,
    chatPolls: chatPolls,
    chatOutbox: outbox,
    chatCopies: copies,
    chatCards: chatCards,
    online: online,
    clock: clock,
    timeZone: zone,
    ids: ids,
    pushMessages: pushes,
    phone: phone,
    textScale: textScale,
    overrides: [planReadyProvider.overrideWithValue(planReady), ...overrides],
  );

  /// Opens the app, then [eventId]'s chat from Home, as the event page's
  /// Chat card does. With [settle] false it lets the first frames run.
  Future<void> open(
    WidgetTester tester,
    String eventId, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
  }) async {
    await pump(tester, phone: phone, textScale: textScale);
    await openChat(tester, eventId, settle: settle);
  }
}

/// Opens [eventId]'s chat over Home.
Future<void> openChat(
  WidgetTester tester,
  String eventId, {
  bool settle = true,
}) async {
  final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
  unawaited(router.push(AppRoutes.chatOn(AppRoutes.home, eventId)));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
}

/// [finder] inside the chat screen.
Finder inChat(Finder finder) =>
    find.descendant(of: find.byType(ChatScreen), matching: finder);

/// Types [text] in the message box.
Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(inChat(find.byType(EditableText)), text);
  await tester.pump();
}

/// Taps Send and lets the send run, unless [settle] is false.
Future<void> tapSend(WidgetTester tester, {bool settle = true}) async {
  await tester.tap(inChat(find.bySemanticsLabel(strings.chatSend)));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Send as it shows now: null while it is off.
VoidCallback? sendAction(WidgetTester tester) =>
    tester.widget<ChatSendButton>(inChat(find.byType(ChatSendButton))).onSend;

/// Records every haptic the app asks for.
List<String> recordHaptics(WidgetTester tester) {
  final haptics = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      haptics.add(call.arguments as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return haptics;
}
