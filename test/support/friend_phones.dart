// Several friends' phones in one widget test, each the whole app on the
// same fake server: one person makes an event on their phone, and the
// others, whose apps had loaded before it existed, pull down to see it.
//
// The phones sit in an IndexedStack, so one is on screen at a time and the
// others keep their state, as a phone in a pocket does: finders, taps and
// the keyboard reach only the one on screen. Each has its own app, its own
// sign-in and its own zone; the crew and the events are one fake server
// that all of them talk to.
//
// The server asks who is calling as `auth.uid()` does. Here that is the
// person whose phone is on screen, so a phone talks to the server only
// while it is shown: [FriendPhones.show] and [FriendPhones.restart] wait
// for everything to settle before the next phone is taken out.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';

import 'app_harness.dart';
import 'fake_auth.dart';
import 'fake_chat_outbox.dart';
import 'fake_chat_repository.dart';
import 'fake_chat_thread_copies.dart';
import 'fake_clock.dart';
import 'fake_crew_repository.dart';
import 'fake_events_repository.dart';
import 'fake_id_maker.dart';
import 'fake_limits_repository.dart';
import 'fake_link_opener.dart';
import 'fake_maps_opener.dart';
import 'fake_member_actions.dart';
import 'fake_online_status.dart';
import 'fake_photos.dart';
import 'fake_profile_repository.dart';
import 'fake_santa_repository.dart';
import 'fake_share_sheet.dart';

/// One friend's phone: who is signed in on it, the zone it is set to, and
/// the ids it picks for new rows ([ids], or seeded ones).
class FriendPhone {
  FriendPhone(this.person, this.zone, {FakeIdMaker? ids})
    : auth = FakeAuth.signedInAs(person),
      ids = ids ?? FakeIdMaker();

  final TestPerson person;
  final PhoneTimeZone zone;
  final FakeAuth auth;
  final FakeIdMaker ids;

  /// Its own waiting chat messages, kept across a restart as the phone
  /// keeps them, and its own connection: set `online` to false to take it
  /// offline.
  final chatOutbox = FakeChatOutbox();
  final online = FakeOnlineStatus();

  /// Its own copies of the chats it last read, kept across a restart.
  final chatCopies = FakeChatThreadCopies();

  /// How many times the app has been opened from scratch on it.
  int opened = 0;

  /// The app as it was last opened: kept, so pumping the phones again
  /// leaves an app that wasn't restarted as it was.
  Widget? _app;
}

/// The seven test people in one group, "The Usuals", Sam its owner, every
/// one with a profile, on a server whose clock is [clock].
class FriendPhones {
  FriendPhones({required this.clock, String groupName = 'The Usuals'}) {
    crew = FakeCrewRepository(
      caller: _caller,
      clock: clock,
      profiles: profiles,
    );
    groupId = crew.addGroup(
      name: groupName,
      members: [for (final person in testPeople) person.id],
    );
    events = FakeEventsRepository.forCrew(crew, caller: _caller, clock: clock);
  }

  final FakeClock clock;
  final profiles = FakeProfileRepository.everyone();
  final limits = FakeLimitsRepository();
  final share = FakeShareSheet();

  /// Blocks and reports, one server for every phone: a block is stored
  /// under the person who made it.
  final blocks = FakeBlocksRepository();
  final reports = FakeReportsRepository();

  /// The group photos in Storage, and the photo the phone being used picks:
  /// set [photoPicker]'s `photo` before a phone chooses one.
  final groupPhotos = FakeGroupPhotoStore();
  final photoPicker = FakePhotoPicker();

  /// Every event's chat, one server for every phone, hearing from the
  /// phone on screen, and out of reach while that phone is offline, as a
  /// real phone with no connection finds it.
  late final chat = FakeChatRepository(
    caller: _caller,
    now: () => clock.now().toUtc(),
  )..reachable = () => _shown?.online.online ?? true;
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final String groupId;

  /// The server's Secret Santa, when a test gives it one: make it with
  /// [caller], so it hears from the phone on screen. Every phone's links
  /// open in [links].
  FakeSantaRepository? santa;
  final links = FakeLinkOpener();

  /// Every phone's maps apps: an iPhone with Apple Maps unless a test says.
  final maps = FakeMapsOpener();

  /// Who is calling the server: the person whose phone is on screen.
  String? caller() => _caller();

  final _phones = <FriendPhone>[];
  FriendPhone? _shown;

  /// The phone on screen.
  FriendPhone get shown => _shown!;

  String? _caller() => _shown?.auth.current?.id;

  /// Opens the app on [phone], for the first time or from scratch again
  /// (a restart: a new app, nothing kept but what the server has), and
  /// shows it. With [settle] false, as for a screen that never settles,
  /// it lets a second of frames run instead of waiting.
  Future<void> restart(
    WidgetTester tester,
    FriendPhone phone, {
    bool settle = true,
  }) async {
    if (!_phones.contains(phone)) _phones.add(phone);
    phone
      ..opened += 1
      .._app = KeyedSubtree(
        key: ValueKey('${phone.person.id} opened ${phone.opened}'),
        child: appOnFakes(
          auth: phone.auth,
          profiles: profiles,
          crew: crew,
          events: events,
          limits: limits,
          share: share,
          blocks: blocks,
          reports: reports,
          photoPicker: photoPicker,
          groupPhotos: groupPhotos,
          chat: chat,
          chatOutbox: phone.chatOutbox,
          chatCopies: phone.chatCopies,
          online: phone.online,
          santa: santa,
          links: links,
          maps: maps,
          clock: clock,
          timeZone: phone.zone,
          ids: phone.ids,
        ),
      );
    await show(tester, phone, settle: settle);
  }

  /// Takes [phone] out of the pocket: it shows as it was left. With
  /// [settle] false it lets a second of frames run instead of waiting.
  Future<void> show(
    WidgetTester tester,
    FriendPhone phone, {
    bool settle = true,
  }) async {
    assert(phone._app != null, 'Open the app on it first, with restart.');
    usePhone(tester, everydayPhone);
    _shown = phone;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: IndexedStack(
          index: _phones.indexOf(phone),
          sizing: StackFit.expand,
          children: [for (final each in _phones) each._app!],
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
  }
}
