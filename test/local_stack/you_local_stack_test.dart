// Sprint 11's "Done when" lines that need the real server, through the
// app's real repositories on the real SupabaseClient, against the LOCAL
// stack, as the test people. The screens' tests are test/features/settings,
// you and calendar_feed; the database's own rules are supabase/tests/
// settings_test.sql, calendar_feed_test.sql, delete_account_test.sql and
// profile_photos_test.sql. This proves the lines through the code the app
// runs:
//
//   1. "Turning one switch off stops that kind of push and no other." The
//      server half: one switch saved off reads back with only that one
//      changed, for each of the four. The push itself is send-push's gate,
//      covered by supabase/functions/send-push/prefs_test.ts (Deno, not run
//      in CI); a real push is a phone step.
//   2. "The feed link shows every event you haven't said no to, plus
//      birthdays when that switch is on. After Make a new link, the old
//      link returns nothing." Over HTTP through the ics function. Skipped
//      when the function isn't served (supabase functions serve).
//   3. "Sign out goes to Welcome, and signing in again brings everything
//      back." The data half: signed out, the person reads nothing; signed in
//      again, the group, event and balance read the same. Welcome itself is
//      test/features/settings/settings_account_test.dart.
//   5. "An owner who taps Delete account is told to transfer the group
//      first." RD022 from the real delete_account.
//   7. "A profile photo set on one phone shows on another." Jordan uploads
//      and sets it; Taylor, a crewmate, reads the path, signs a link and
//      downloads the bytes; Alex, in no group, can't.
//   4. "After Delete account, friends still read 'You owe Taylor $12', and
//      Taylor's old sign-in no longer works." Last, because it is permanent.
//
// Line 6 (Delete can be started from inside the app) is the widget test
// test/features/settings/account_path_test.dart.
//
// Run it with the local stack up and a freshly reset database:
//   flutter test --tags local_stack --run-skipped test/local_stack/you_local_stack_test.dart
// It deletes Taylor's account for good and leaves other data behind, so
// run `supabase db reset --local` after it, before any other local-stack
// file or `supabase test db`.
@Tags(['local_stack'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/auth/stand_in/stand_in_auth.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/id_maker.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/core/photos/supabase_profile_photo_store.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_link.dart';
import 'package:rounds/features/calendar_feed/supabase_calendar_feed_repository.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/money/balance.dart';
import 'package:rounds/features/money/supabase_money_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/settings/notification_prefs.dart';
import 'package:rounds/features/settings/settings_failure.dart';
import 'package:rounds/features/settings/supabase_account_repository.dart';
import 'package:rounds/features/settings/supabase_settings_repository.dart';
import 'package:rounds/features/you/supabase_you_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final taylor = testPeople[6];

class _FixedIds implements IdMaker {
  _FixedIds(this._random);
  final Random _random;
  @override
  String newId() => randomUuid(_random);
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late LocalPerson asAlex;
  late LocalPerson asTaylor;
  late String groupId;
  final ids = _FixedIds(Random(20261301));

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

  Future<void> bringIn(LocalPerson person) async {
    if (await person.crew.myGroupId(person.id) != null) return;
    final invite = await asSam.crew.invite(groupId);
    expect(await person.crew.joinGroup(invite.code), groupId);
  }

  Future<String> newEvent(LocalPerson host, String title, int day) =>
      host.events.create(
        groupId,
        EventDraft(title: title, day: CalendarDay(2030, 3, day)),
        zone: FakeTimeZone.central,
        eventId: ids.newId(),
      );

  Future<({int status, String type, String body})> get(String url) async {
    final http = HttpClient();
    try {
      final response = await (await http.getUrl(Uri.parse(url))).close();
      return (
        status: response.statusCode,
        type: response.headers.contentType?.mimeType ?? '',
        body: await utf8.decodeStream(response),
      );
    } finally {
      http.close();
    }
  }

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asAlex = await stack.signInAs(alex);
    asTaylor = await stack.signInAs(taylor);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asAlex, 11, 30);
    await saveProfile(asTaylor, 5, 9);
    groupId =
        await asSam.crew.myGroupId(sam.id) ??
        await asSam.crew.startGroup('The Usuals');
    await bringIn(asJordan);
    await bringIn(asTaylor);
    expect(
      await asAlex.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
  });
  tearDownAll(() => stack.close());

  test(
    'line 1: each switch saved off reads back with only that one off',
    () async {
      final settings = SupabaseSettingsRepository(asJordan.client);
      expect(await settings.prefs(), NotificationPrefs.allOn);
      for (final which in PrefSwitch.values) {
        final off = NotificationPrefs.allOn.withSwitch(which, false);
        await settings.save(off);
        final read = await settings.prefs();
        for (final other in PrefSwitch.values) {
          expect(
            read.isOn(other),
            other != which,
            reason: '$other after turning $which off',
          );
        }
        expect(read.leadTimes, NotificationPrefs.allOn.leadTimes);
      }
      // Reminder times are saved with the row and read back too.
      final times = NotificationPrefs.allOn
          .withLeadTime(LeadTime.week, false)
          .withLeadTime(LeadTime.hours, false);
      await settings.save(times);
      expect((await settings.prefs()).leadTimes, {LeadTime.day});
      await settings.save(NotificationPrefs.allOn);
      expect(await settings.prefs(), NotificationPrefs.allOn);
      // Someone else's choices were never touched.
      expect(
        await SupabaseSettingsRepository(asSam.client).prefs(),
        NotificationPrefs.allOn,
      );
    },
  );

  test('line 2: the feed over HTTP, birthdays, and Make a new link', () async {
    final probe = await get('${stack.url}/functions/v1/ics/0000.ics');
    if (probe.body.contains('Function not found')) {
      markTestSkipped(
        'The ics function is not served. Run supabase functions serve.',
      );
      return;
    }
    final feeds = SupabaseCalendarFeedRepository(asSam.client);
    final unanswered = await newEvent(asJordan, 'Unanswered brunch', 10);
    final yes = await newEvent(asJordan, 'Said yes picnic', 11);
    final no = await newEvent(asJordan, 'Said no bowling', 12);
    expect(unanswered, isNotEmpty);
    await asSam.events.answer(
      yes,
      personId: sam.id,
      response: RsvpResponse.going,
    );
    await asSam.events.answer(no, personId: sam.id, response: RsvpResponse.no);

    final feed = await feeds.myFeed();
    expect(feed.birthdays, isFalse);
    final oldLink = CalendarFeedLink(
      feed.token,
      base: '${stack.url}/functions/v1/ics',
    ).full;
    var read = await get(oldLink);
    expect(read.status, 200);
    expect(read.type, 'text/calendar');
    expect(read.body, contains('Unanswered brunch'));
    expect(read.body, contains('Said yes picnic'));
    expect(read.body, isNot(contains('Said no bowling')));
    expect(read.body, isNot(contains('birthday')));

    await feeds.setBirthdays(true);
    read = await get(oldLink);
    expect(read.body, contains('Jordan’s birthday'));
    expect(read.body, contains('Taylor’s birthday'));
    await feeds.setBirthdays(false);
    expect((await get(oldLink)).body, isNot(contains('birthday')));

    final newToken = await feeds.replaceLink();
    expect(newToken, isNot(feed.token));
    final oldNow = await get(oldLink);
    expect(oldNow.status, 404);
    expect(oldNow.body, isNot(contains('Unanswered brunch')));
    final fresh = await get(
      CalendarFeedLink(newToken, base: '${stack.url}/functions/v1/ics').full,
    );
    expect(fresh.status, 200);
    expect(fresh.body, contains('Said yes picnic'));
    // Jordan's own link is a different one and still works.
    final jordansFeed = await SupabaseCalendarFeedRepository(
      asJordan.client,
    ).myFeed();
    expect(jordansFeed.token, isNot(newToken));
  });

  test(
    'line 3: signed out reads nothing; signed in again, all comes back',
    () async {
      final eventId = await newEvent(asSam, 'Round two', 20);
      final expenseId = ids.newId();
      await SupabaseMoneyRepository(asSam.client).addExpense(
        expenseId: expenseId,
        eventId: eventId,
        amountCents: 1200,
        note: 'Snacks',
        people: {sam.id, jordan.id},
      );
      Future<List<Object?>> snapshot(SupabaseClient c, String personId) async {
        final crew = asSam.crew;
        final money = SupabaseMoneyRepository(c);
        final overview = await money.overview(MoneyScope.group(groupId));
        return [
          await crew.myGroupId(personId),
          (await asSam.events.event(eventId)).event.title,
          overview.owedToYouCents,
          overview.youOweCents,
        ];
      }

      final before = await snapshot(asSam.client, sam.id);
      expect(before[2], 600);

      final phone = stack.signedOut();
      await StandInAuth(
        phone.auth,
        password: localTestPeoplePassword,
      ).signInAs(sam);
      await phone.auth.signOut();
      expect(phone.auth.currentUser, isNull);
      final signedOutBalances = await SupabaseMoneyRepository(phone)
          .overview(MoneyScope.group(groupId))
          .then<Object?>((o) => o.owedToYouCents)
          .catchError((Object _) => 'refused');
      expect(
        signedOutBalances == 'refused' || signedOutBalances == 0,
        isTrue,
        reason: 'signed out, nothing of Sam\'s is read',
      );
      await expectLater(
        phone.from('groups').select('id'),
        throwsA(isA<PostgrestException>()),
        reason: 'signed out, the anon role is refused the groups',
      );

      await StandInAuth(
        phone.auth,
        password: localTestPeoplePassword,
      ).signInAs(sam);
      expect(phone.auth.currentUser?.id, sam.id);
      final overview = await SupabaseMoneyRepository(
        phone,
      ).overview(MoneyScope.group(groupId));
      expect(overview.owedToYouCents, before[2]);
      expect(overview.youOweCents, before[3]);
      final back = LocalPerson(sam, phone);
      expect(await back.crew.myGroupId(sam.id), before[0]);
      expect((await back.events.event(eventId)).event.title, before[1]);
      expect(
        (await SupabaseYouRepository(phone).profile(sam.id)).firstName,
        'Sam',
      );
    },
  );

  test(
    'line 5: an owner who deletes the account is told to transfer first',
    () async {
      await expectLater(
        SupabaseAccountRepository(asSam.client).deleteAccount(),
        throwsA(
          isA<SettingsFailure>().having(
            (f) => f.kind,
            'kind',
            SettingsFailureKind.ownerMustTransfer,
          ),
        ),
      );
      // Nothing was deleted: Sam still signs in and still owns the group.
      expect(await asSam.crew.myGroupId(sam.id), groupId);
      expect(
        (await SupabaseYouRepository(asSam.client).profile(sam.id)).firstName,
        'Sam',
      );
    },
  );

  test(
    'line 7: Jordan\'s photo reads on Taylor\'s phone, not on Alex\'s',
    () async {
      final bytes = Uint8List.fromList([
        0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 0x4A, 0x46, 0x49, 0x46, 0, 1, //
        1, 0, 0, 1, 0, 1, 0, 0, 0xFF, 0xD9, //
      ]);
      final store = SupabaseProfilePhotoStore(asJordan.client, ids);
      final path = await store.upload(jordan.id, bytes);
      expect(path, startsWith('${jordan.id}/'));
      await SupabaseYouRepository(asJordan.client).setPhoto(path);

      Future<String?> avatarSeenBy(LocalPerson person) async {
        final rows = await person.client
            .from('profiles')
            .select('avatar_url')
            .eq('id', jordan.id);
        return rows.isEmpty ? null : rows.first['avatar_url'] as String?;
      }

      expect(await avatarSeenBy(asTaylor), path);
      final taylorsLink = await SupabaseProfilePhotoStore(
        asTaylor.client,
        ids,
      ).link(path);
      expect(taylorsLink.path, contains('profile-photos'));
      final downloaded = await asTaylor.client.storage
          .from('profile-photos')
          .download(path);
      expect(downloaded, bytes);

      expect(await avatarSeenBy(asAlex), isNull);
      await expectLater(
        SupabaseProfilePhotoStore(asAlex.client, ids).link(path),
        throwsA(anything),
      );
      await expectLater(
        asAlex.client.storage.from('profile-photos').download(path),
        throwsA(isA<StorageException>()),
      );
      // And a signed-out caller.
      await expectLater(
        stack.signedOut().storage.from('profile-photos').download(path),
        throwsA(isA<StorageException>()),
      );
    },
  );

  test('line 4: after Taylor deletes her account, Jordan still reads '
      '"You owe Taylor \$12" and her sign-in is gone', () async {
    final eventId = await newEvent(asTaylor, 'Taylor hosts', 25);
    await SupabaseMoneyRepository(asTaylor.client).addExpense(
      expenseId: ids.newId(),
      eventId: eventId,
      amountCents: 2400,
      note: 'Tacos',
      people: {taylor.id, jordan.id},
    );
    final jordans = SupabaseMoneyRepository(asJordan.client);
    Future<Balance> owedToTaylor() async => (await jordans.overview(
      MoneyScope.group(groupId),
    )).balances.singleWhere((b) => b.personId == taylor.id);
    final before = await owedToTaylor();
    expect(before.name, 'Taylor');
    expect(before.youOweCents, 1200);
    final itemsBefore = await jordans.balanceItems(
      taylor.id,
      MoneyScope.group(groupId),
    );

    await SupabaseAccountRepository(asTaylor.client).deleteAccount();

    final after = await owedToTaylor();
    expect(after.name, 'Taylor');
    expect(after.youOweCents, 1200);
    final itemsAfter = await jordans.balanceItems(
      taylor.id,
      MoneyScope.group(groupId),
    );
    expect(
      itemsAfter.map((i) => i.shareCents),
      itemsBefore.map((i) => i.shareCents),
    );
    expect(itemsAfter, isNotEmpty);

    await expectLater(
      stack.signedOut().auth.signInWithPassword(
        email: taylor.email,
        password: localTestPeoplePassword,
      ),
      throwsA(isA<AuthException>()),
    );
  });
}
