// photos-2's lines that need the real server, through the app's real
// repositories (SupabaseEventPhotoStore, SupabaseEventPhotosRepository,
// SupabaseGroupLimitsRepository, SupabaseChatRepository) on the real
// SupabaseClient, Storage and Realtime, against the LOCAL stack, as the test
// people. The fakes' tests prove the screens (test/features/photos); the
// database's own rules are supabase/tests/event_photos_test.sql and
// photo_ask_test.sql, which only imitate Storage. This proves the same
// through the code the app runs:
//
//   1. A free group's host gives an event a cover, a member gets the real
//      file, and nothing else about photos opens up: no album, no photo on
//      the event, no ordinary photo, no cover from anyone but the host.
//   2. A new cover takes the old one's place, and the old one's files stop
//      opening. A second phone hears it.
//   3. Someone in no group gets no cover, no link and no file.
//   4. With Rounds+ a photo made the cover stays when the cover goes, and
//      "removing the cover photo clears the cover".
//   5. "The ask posts once per event and only in Rounds+ groups", and the
//      app reads its card and the 30 days.
//
// Run it with the local stack up (supabase start) and a freshly reset
// database (supabase db reset):
//   flutter test --tags local_stack --run-skipped test/local_stack/event_covers_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// An event can't be made in the past through the app, and the ask is
// pg_cron's to post, so those two and the test pass's switch are set up in
// the local database with `supabase db query`, which is local unless told
// otherwise. Everything the test checks goes through the app's code.
//
// It leaves the local data as the other local-stack files expect it: Sam
// owns The Usuals with Jordan in it, and Alex is in no group. It leaves two
// events and a Rounds+ that ended.
@Tags(['local_stack'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/config/supabase_group_limits_repository.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photo_store.dart';
import 'package:rounds/features/photos/data/supabase_event_photo_store.dart';
import 'package:rounds/features/photos/data/supabase_event_photos_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// Long enough for a change to reach a phone on this computer's stack, and
/// for Realtime to really hear once it says it has joined.
const heardWithin = Duration(seconds: 10);
const joinsWithin = Duration(seconds: 3);

Matcher failsWith(EventPhotoFailureKind kind) =>
    throwsA(isA<EventPhotoFailure>().having((f) => f.kind, 'kind', kind));

/// Runs [sql] in the local database, and nowhere else.
Future<void> setUpLocally(String sql) async {
  final run = await Process.run('supabase', ['db', 'query', sql]);
  if (run.exitCode != 0) {
    throw StateError('supabase db query failed.\n${run.stderr}');
  }
}

/// A small real picture of one [shade], so two can be told apart.
Uint8List jpegOf(int shade) => img.encodeJpg(
  img.fill(
    img.Image(width: 60, height: 40),
    color: img.ColorRgb8(shade, shade, shade),
  ),
);

/// Opens [link] as the app's pictures do: with nothing but the link.
Future<int> statusOf(Uri link) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(link)).close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late SupabaseEventPhotoStore samsStore;
  late SupabaseEventPhotoStore jordansStore;
  late SupabaseEventPhotosRepository jordans;
  late SupabaseEventPhotosRepository alexs;
  late String groupId;
  late String freeEventId;
  late String plusEventId;

  Future<void> saveProfile(LocalPerson person, int month, int day) async {
    if (await person.profiles.hasProfile(person.id)) return;
    await person.profiles.saveProfile(
      person.id,
      ProfileDraft(
        firstName: person.person.firstName,
        birthMonth: month,
        birthDay: day,
      ),
    );
  }

  Future<void> roundsPlus(String state) => asSam.client.rpc<Object?>(
    'set_test_plus',
    params: {'group_id': groupId, 'state': state},
  );

  /// The queue's three steps, one after the other. Returns the photo's id.
  Future<String> add(
    EventPhotoStore store,
    String eventId, {
    required bool forCover,
    int shade = 120,
  }) async {
    final photoId = randomUuid();
    await store.start(
      eventId: eventId,
      photoId: photoId,
      width: 60,
      height: 40,
      forCover: forCover,
    );
    for (final small in [true, false]) {
      await store.upload(
        eventId: eventId,
        photoId: photoId,
        small: small,
        jpeg: jpegOf(shade),
      );
    }
    await store.finish(photoId);
    return photoId;
  }

  String path(String eventId, String photoId, {bool small = false}) =>
      eventPhotoPath(eventId: eventId, photoId: photoId, small: small);

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    final asAlex = await stack.signInAs(alex);
    samsStore = SupabaseEventPhotoStore(asSam.client);
    jordansStore = SupabaseEventPhotoStore(asJordan.client);
    jordans = SupabaseEventPhotosRepository(asJordan.client);
    alexs = SupabaseEventPhotosRepository(asAlex.client);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asAlex, 11, 30);
    groupId =
        await asSam.crew.myGroupId(sam.id) ??
        await asSam.crew.startGroup('The Usuals');
    if (await asJordan.crew.myGroupId(jordan.id) == null) {
      final invite = await asSam.crew.invite(groupId);
      expect(await asJordan.crew.joinGroup(invite.code), groupId);
    }
    Future<String> event(String title) => asSam.events.create(
      groupId,
      EventDraft(title: title, day: const CalendarDay(2030, 6, 15)),
      zone: FakeTimeZone.central,
      eventId: randomUuid(),
    );
    freeEventId = await event('Lake day');
    plusEventId = await event('Bonfire night');
    await setUpLocally(
      "update public.app_config set value = 'true' "
      "where key = 'plus_test_switch'",
    );
    await roundsPlus('off');
  });
  tearDownAll(() => stack.close());

  group('without Rounds+', () {
    late String firstId;

    test('the host gives an event a cover, and a member gets the picture '
        'itself and nothing else of photos', () async {
      firstId = await add(samsStore, freeEventId, forCover: true, shade: 40);

      expect((await jordans.covers())[freeEventId], firstId);
      for (final small in [true, false]) {
        final file = path(freeEventId, firstId, small: small);
        expect(await jordans.file(file), jpegOf(40));
        expect(await statusOf((await jordans.links([file]))[file]!), 200);
      }
      expect(await jordans.photos(freeEventId), isEmpty);
      expect((await jordans.album(groupId)).events, isEmpty);
    });

    test('nobody adds an ordinary photo, and only the host a cover', () async {
      for (final store in [samsStore, jordansStore]) {
        await expectLater(
          add(store, freeEventId, forCover: false),
          failsWith(EventPhotoFailureKind.needsPlus),
        );
      }
      await expectLater(
        add(jordansStore, freeEventId, forCover: true),
        failsWith(EventPhotoFailureKind.notYours),
      );
      // Straight to Storage, with no place kept for it.
      await expectLater(
        samsStore.upload(
          eventId: freeEventId,
          photoId: randomUuid(),
          small: false,
          jpeg: jpegOf(1),
        ),
        failsWith(EventPhotoFailureKind.placeLost),
      );
    });

    test('someone in no group gets no cover, link or file', () async {
      final file = path(freeEventId, firstId);
      expect(await alexs.covers(), isEmpty);
      expect(await alexs.links([file]), isEmpty);
      await expectLater(
        alexs.file(file),
        failsWith(EventPhotoFailureKind.notFound),
      );
    });

    test('a new cover takes its place, a second phone hears it, and the old '
        'files stop opening', () async {
      final heard = <String?>[];
      final listening = jordans.changes().listen(heard.add);
      addTearDown(listening.cancel);
      await Future<void>.delayed(joinsWithin);
      heard.clear();

      final secondId = await add(
        samsStore,
        freeEventId,
        forCover: true,
        shade: 200,
      );
      final giveUpAt = DateTime.now().add(heardWithin);
      while (!heard.contains(freeEventId) &&
          DateTime.now().isBefore(giveUpAt)) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(heard, contains(freeEventId));

      expect((await jordans.covers())[freeEventId], secondId);
      expect(await jordans.file(path(freeEventId, secondId)), jpegOf(200));
      final old = path(freeEventId, firstId);
      expect(await jordans.links([old]), isEmpty);
      await expectLater(
        jordans.file(old),
        failsWith(EventPhotoFailureKind.notFound),
      );
    });

    test('taking the cover off takes its picture too', () async {
      final coverId = (await jordans.covers())[freeEventId]!;
      await samsStore.setCover(eventId: freeEventId, photoId: null);
      expect(await jordans.covers(), isEmpty);
      await expectLater(
        jordans.file(path(freeEventId, coverId)),
        failsWith(EventPhotoFailureKind.notFound),
      );
    });
  });

  group('with Rounds+', () {
    setUpAll(() => roundsPlus('active'));

    test("a photo made the cover stays when the cover goes, and removing the "
        'cover photo clears the cover', () async {
      final photoId = await add(jordansStore, plusEventId, forCover: false);
      await samsStore.setCover(eventId: plusEventId, photoId: photoId);
      expect((await jordans.covers())[plusEventId], photoId);

      await samsStore.setCover(eventId: plusEventId, photoId: null);
      expect(await jordans.covers(), isEmpty);
      expect((await jordans.photos(plusEventId)).single.id, photoId);

      await samsStore.setCover(eventId: plusEventId, photoId: photoId);
      await jordansStore.remove(photoId);
      expect(await jordans.covers(), isEmpty);
      expect(await jordans.photos(plusEventId), isEmpty);
    });

    test('the ask is posted once, as a card the app reads, and the chat is '
        'kept 30 days', () async {
      for (final person in [asSam, asJordan]) {
        await person.events.answer(
          plusEventId,
          personId: person.id,
          response: RsvpResponse.going,
        );
      }
      // The bonfire was the evening before 10 AM today, Central.
      const day =
          "((now() at time zone 'America/Chicago')::date + time '10:00') "
          "at time zone 'America/Chicago'";
      await setUpLocally(
        "update public.events set starts_at = $day - interval '15 hours', "
        "ends_at = $day - interval '12 hours', starts_on = null, "
        "time_zone = 'America/Chicago' where id = '$plusEventId'",
      );
      await setUpLocally('select public.post_photo_asks($day)');
      await setUpLocally(
        "select public.post_photo_asks($day + interval '15 minutes')",
      );

      final chat = SupabaseChatRepository(asJordan.client);
      final asks = [
        for (final message in await chat.messages(ChatRoom.event(plusEventId)))
          if (message.card case final ChatPhotoAskCard ask) ask,
      ];
      expect(asks, [const ChatPhotoAskCard(night: true)]);

      final limits = await SupabaseGroupLimitsRepository(
        asJordan.client,
      ).read(groupId);
      expect(limits.eventChat.month?.keepDays, 30);
    });

    tearDownAll(() => roundsPlus('lapsed'));
  });
}
