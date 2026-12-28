import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/app.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/captcha_tokens.dart';
import 'package:rounds/core/auth/captcha_tokens_provider.dart';
import 'package:rounds/core/auth/sign_in_method.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/config/group_limits_providers.dart';
import 'package:rounds/core/config/group_plus_memory.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/ids/id_maker.dart';
import 'package:rounds/core/ids/id_maker_provider.dart';
import 'package:rounds/core/calendar/calendar_providers.dart';
import 'package:rounds/core/links/incoming_links.dart';
import 'package:rounds/core/links/link_providers.dart';
import 'package:rounds/core/maps/maps_providers.dart';
import 'package:rounds/core/photos/person_photo_providers.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';
import 'package:rounds/core/pushes/push_messages.dart';
import 'package:rounds/core/pushes/push_providers.dart';
import 'package:rounds/core/share/share_providers.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository_provider.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository_provider.dart';
import 'package:rounds/features/money/money_providers.dart';
import 'package:rounds/features/photos/data/event_photo_providers.dart';
import 'package:rounds/features/photos/data/photo_reads.dart';
import 'package:rounds/features/photos/data/photo_shrinker.dart';
import 'package:rounds/features/pass_split/pass_split_providers.dart';
import 'package:rounds/features/plus/pass/pass_providers.dart';
import 'package:rounds/features/plus/store/plus_store.dart';
import 'package:rounds/features/plus/store/plus_store_providers.dart';
import 'package:rounds/features/split/split_providers.dart';
import 'package:rounds/features/waiting/waiting_providers.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_providers.dart';
import 'package:rounds/features/calendar_feed/calendar_feed_providers.dart';
import 'package:rounds/features/you/you_providers.dart';
import 'package:rounds/features/chat/chat_providers.dart';
import 'package:rounds/features/chat_cards/chat_cards_providers.dart';
import 'package:rounds/features/chat_cards/chat_cards_repository.dart';
import 'package:rounds/features/chat_poll/chat_poll_providers.dart';
import 'package:rounds/features/headcount/headcount_providers.dart';
import 'package:rounds/features/circles/circles_providers.dart';
import 'package:rounds/features/settings/settings_providers.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/poll/poll_providers.dart';
import 'package:rounds/features/nudge/nudge_providers.dart';
import 'package:rounds/features/group_theme/group_theme_providers.dart';
import 'package:rounds/features/groups/groups_providers.dart';
import 'package:rounds/features/nudge_voice/nudge_voice_providers.dart';
import 'package:rounds/features/one_offs/claim/pending_guest_claim.dart';
import 'package:rounds/features/one_offs/one_offs_providers.dart';
import 'package:rounds/features/places/places_providers.dart';
import 'package:rounds/features/home/saved/saved_plans_providers.dart';
import 'package:rounds/features/inbox/inbox_providers.dart';
import 'package:rounds/features/invite/invite_providers.dart';
import 'package:rounds/features/invite/invite_repository.dart';
import 'package:rounds/features/invite/pending_invite.dart';
import 'package:rounds/features/invite/seen_invite.dart';
import 'package:rounds/features/member/member_providers.dart';
import 'package:rounds/features/profile/profile_providers.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import 'every_group_wears.dart';
import 'fake_auth.dart';
import 'fake_birthday_repository.dart';
import 'fake_chip_in_repository.dart';
import 'fake_wishlist_repository.dart';
import 'fake_chat_outbox.dart';
import 'fake_chat_repository.dart';
import 'fake_chat_thread_copies.dart';
import 'fake_chat_poll_repository.dart';
import 'fake_live_chat_cards.dart';
import 'fake_headcount_repository.dart';
import 'fake_clock.dart';
import 'fake_circles_repository.dart';
import 'fake_crew_repository.dart';
import 'fake_groups_repository.dart';
import 'fake_one_offs_repository.dart';
import 'memory_group_plus.dart';
import 'memory_guest_claim_store.dart';
import 'fake_last_group_store.dart';
import 'fake_apple_revoke.dart';
import 'fake_apple_sign_in.dart';
import 'fake_email_code_sign_in.dart';
import 'fake_events_repository.dart';
import 'fake_polls_repository.dart';
import 'fake_inbox_repository.dart';
import 'fake_id_maker.dart';
import 'fake_group_limits_repository.dart';
import 'fake_group_theme_repository.dart';
import 'fake_limits_repository.dart';
import 'fake_calendar_adder.dart';
import 'fake_calendar_feed_repository.dart';
import 'fake_calendar_subscriber.dart';
import 'fake_link_opener.dart';
import 'fake_maps_opener.dart';
import 'fake_member_actions.dart';
import 'fake_event_photo_store.dart';
import 'fake_event_photos.dart';
import 'fake_pass_repository.dart';
import 'fake_pass_split_repository.dart';
import 'fake_photos.dart';
import 'fake_plus_store.dart';
import 'fake_nudge_repository.dart';
import 'fake_nudge_voice_repository.dart';
import 'fake_money_repository.dart';
import 'fake_split_repository.dart';
import 'fake_waiting_repository.dart';
import 'fake_auto_nudges_repository.dart';
import 'fake_you_repository.dart';
import 'fake_online_status.dart';
import 'fake_profile_photos.dart';
import 'fake_profile_repository.dart';
import 'fake_pushes.dart';
import 'fake_recent_places_repository.dart';
import 'fake_santa_repository.dart';
import 'fake_saved_groups_store.dart';
import 'fake_saved_plans_store.dart';
import 'fake_settings.dart';
import 'fake_share_sheet.dart';
import 'fake_time_zone.dart';
import 'memory_invite_store.dart';

export 'fake_clock.dart' show testToday;

/// A phone to pump the app on: its size in points and its safe areas.
class Phone {
  const Phone(this.name, this.size, this.safeArea);

  final String name;
  final Size size;
  final FakeViewPadding safeArea;
}

/// The smallest phone the build rules name: iPhone SE (1st gen) size, a
/// 20 pt status bar and no home indicator.
const smallestPhone = Phone(
  'smallest phone 320x568',
  Size(320, 568),
  FakeViewPadding(top: 20),
);

/// The largest: Pro Max size, with the island and the home indicator.
const largestPhone = Phone(
  'largest phone 430x932',
  Size(430, 932),
  FakeViewPadding(top: 59, bottom: 34),
);

/// An everyday phone, for tests that aren't about size.
const everydayPhone = Phone(
  'phone 390x844',
  Size(390, 844),
  FakeViewPadding(top: 47, bottom: 34),
);

/// iPhone's largest text size, about 3.1 times the default (decision 28).
const double largestTextScale = 3.1;

/// The text sizes the phone-size tests run at: the default, twice it, and
/// iPhone's largest (decision 28).
const phoneTextScales = [1.0, 2.0, largestTextScale];

/// The English strings, so tests read the words the app shows.
final AppLocalizations strings = lookupAppLocalizations(const Locale('en'));

/// Pumps the whole app, as `main.dart` does, with [auth] and [signInAs] in
/// place of the stand-in, on [phone] at [textScale] times the text size.
///
/// The data comes from fakes. By default all seven test people have a
/// profile and are in one group, so a signed-in person opens on the tabs;
/// pass [profiles] and [crew] to start someone elsewhere, such as a
/// brand-new person with neither. The app and the default crew read the
/// same [clock], so invites run out against the app's "now"; a [crew] of
/// your own takes its own clock. The default [events] has no events yet,
/// with the crew's membership, and stamps new ones with [clock]. The phone
/// is in the machine's own zone unless [timeZone] puts it in another, such
/// as `FakeTimeZone.eastern`; the default [events] ends each event's day
/// in that zone too. The zone's name, sent with an event, is [zoneName]'s
/// (`FakeZoneName`, "America/Chicago" by default). New ids, such as a new
/// event's, come from [ids], or a [FakeIdMaker] of the test's own seeded
/// ones.
///
/// Secret Santa reads [santa], when given, the host's nudges go to
/// [nudges] (`FakeNudgeRepository`), the bell's list is [inbox] (an
/// empty one by default), and links open in [links]
/// (`FakeLinkOpener`). Money is [money] (`FakeMoneyRepository`, with no
/// costs by default, for whoever [auth] signs in; Sprint 10), and the
/// host's split offers are [splits] (`FakeSplitRepository`, none by
/// default; money-1), what a group's Rounds+ cost and its split is
/// [passSplits] (`FakePassSplitRepository`, nobody having paid by default;
/// plus-3), events' photos are [eventPhotos] (`FakeEventPhotos`,
/// none by default; photos-1), Who hasn't is [waiting] (`FakeWaitingRepository`,
/// nobody waiting by default; nudges-1), and an event's automatic nudges
/// are [autoNudges] (`FakeAutoNudgesRepository`, off by default;
/// nudges-1). Calendar
/// feed reads [calendarFeed] (`FakeCalendarFeedRepository`, the board's
/// link by default) and subscribes through [calendarSubscriber]
/// (`FakeCalendarSubscriber`; Sprint 11). Your own profile is [you]
/// (`FakeYouRepository`, everyone as the default crew has them; Sprint
/// 11). The sign-in screens send and check codes through
/// [emailSignIn] (`FakeEmailCodeSignIn`) and sign in with Apple through
/// [appleSignIn] (`FakeAppleSignIn`); Delete account revokes Apple's
/// token through [appleRevoke] (`FakeAppleRevoke`, an email account by
/// default). Each send and password sign-in
/// with a token from [captchaTokens] (when not given, the app config's
/// empty site key gives `NoCaptchaTokens`, so none). With [signInAsOffered] false the app is as a release build
/// shows it: no "Sign in as". Welcome offers [signInMethods] in place of
/// the app config's.
///
/// Pushes go through fakes: the phone's permission ([pushPermission],
/// askable by default), whether Allow notifications was answered
/// ([notifyAsk], already answered by default, so a set-up person opens on
/// the tabs), this phone's token on the server ([devices]), and, when
/// given, the push service ([pushMessages]; otherwise none, as before
/// Firebase).
///
/// Profile photos are [profilePhotos], person id to path (none by
/// default; change the map and invalidate `profilePhotoPathsProvider` to
/// read it again), stored in [profilePhotoStore], and drawn as
/// `TestPhoto`s, so no network is touched, unless [photoImages] makes the
/// picture at a link itself, as the board shots of the photo screens do.
/// They also make a photo's small copy themselves ([photoShrinker]), so a
/// tile on its way up shows a picture.
/// Settings goes through fakes too (Sprint 11): the notification choices
/// ([settings], everything on), the account ([account]), the mail app
/// ([helpMail]) and, when given, Help's address and the terms page
/// ([settingsLinks]; otherwise the app config's: the help address, and no
/// terms page while `WEB_BASE` is unset).
///
/// A group's limits are [groupLimits] (`FakeGroupLimitsRepository`, a
/// group without Rounds+ by default), and whether a group had Rounds+ is
/// remembered in [groupPlus] (`MemoryGroupPlus`, nothing remembered;
/// limits-1). The themes the owners picked are [groupThemes]
/// (`FakeGroupThemeRepository`, none by default), and what the phone kept
/// of them before it started is [groupThemeMemory] (nothing by default;
/// themes-1). A group's pass is in [passes] (`FakePassRepository`, no pass
/// by default), and Rounds+ is bought in [plusStore] (plus-1; without one,
/// what a debug build has while Apple has no products: the stand-in on an
/// iPhone, nothing on Android). The voice a group's nudges are worded in is
/// in [nudgeVoices] (`FakeNudgeVoiceRepository`, Standard by default;
/// plus-2).
///
/// The Where sheet's recent places are [recentPlaces]
/// (`FakeRecentPlacesRepository`, the places of [events]' events by
/// default) and what the phone keeps of them is [placesMemory]
/// (`MemoryPlacesMemory`, nothing kept by default; places-1).
///
/// It waits for everything to settle, unless [settle] is false: a screen
/// still loading shows the breathing loader, which never settles.
Future<void> pumpApp(
  WidgetTester tester, {
  required FakeAuth auth,
  FakeSignInAs? signInAs,
  FakeEmailCodeSignIn? emailSignIn,
  CaptchaTokens? captchaTokens,
  FakeAppleSignIn? appleSignIn,
  FakeAppleRevoke? appleRevoke,
  bool signInAsOffered = true,
  List<SignInMethod>? signInMethods,
  FakeProfileRepository? profiles,
  FakeCrewRepository? crew,
  FakeEventsRepository? events,
  FakeCirclesRepository? circles,
  FakePollsRepository? polls,
  FakeLimitsRepository? limits,
  FakeGroupLimitsRepository? groupLimits,
  GroupPlusMemory? groupPlus,
  FakeGroupThemeRepository? groupThemes,
  MemoryGroupThemes? groupThemeMemory,
  FakePassRepository? passes,
  FakeNudgeVoiceRepository? nudgeVoices,
  PlusStore? plusStore,
  FakeShareSheet? share,
  FakeSantaRepository? santa,
  FakeNudgeRepository? nudges,
  FakeInboxRepository? inbox,
  FakeLinkOpener? links,
  FakeMapsOpener? maps,
  FakeCalendarAdder? calendar,
  Clock? clock,
  PhoneTimeZone? timeZone,
  FakeZoneName? zoneName,
  IdMaker? ids,
  FakePushPermission? pushPermission,
  FakeNotifyAskStore? notifyAsk,
  FakeDeviceRepository? devices,
  PushMessages? pushMessages,
  FakeBlocksRepository? blocks,
  FakeReportsRepository? reports,
  FakePhotoPicker? photoPicker,
  FakeGroupPhotoStore? groupPhotos,
  Map<String, String>? profilePhotos,
  ProfilePhotoStore? profilePhotoStore,
  FakeChatRepository? chat,
  FakeHeadcountRepository? headcounts,
  FakeChatPollRepository? chatPolls,
  ChatCardsRepository? chatCards,
  FakeChatOutbox? chatOutbox,
  FakeChatThreadCopies? chatCopies,
  FakeOnlineStatus? online,
  FakeMoneyRepository? money,
  FakeSplitRepository? splits,
  FakePassSplitRepository? passSplits,
  FakeEventPhotos? eventPhotos,
  ImageProvider Function(Uri link)? photoImages,
  PhotoShrinker? photoShrinker,
  FakeBirthdayRepository? birthdays,
  FakeWishlistRepository? wishlists,
  FakeChipInRepository? chipIns,
  FakeWaitingRepository? waiting,
  FakeAutoNudgesRepository? autoNudges,
  FakeCalendarFeedRepository? calendarFeed,
  FakeCalendarSubscriber? calendarSubscriber,
  FakeSettingsRepository? settings,
  FakeAccountRepository? account,
  FakeHelpMail? helpMail,
  SettingsLinks? settingsLinks,
  FakeYouRepository? you,
  IncomingLinks? incomingLinks,
  String? pendingInviteAtStart,
  String? seenInviteAtStart,
  InviteRepository? invitePreviews,
  FakeSavedPlansStore? savedPlans,
  FakeRecentPlacesRepository? recentPlaces,
  MemoryPlacesMemory? placesMemory,
  FakeGroupsRepository? groups,
  FakeOneOffsRepository? oneOffs,
  FakeLastGroupStore? lastGroup,
  FakeSavedGroupsStore? savedGroups,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  usePhone(tester, phone);
  await tester.pumpWidget(
    appOnFakes(
      auth: auth,
      signInAs: signInAs,
      emailSignIn: emailSignIn,
      captchaTokens: captchaTokens,
      appleSignIn: appleSignIn,
      appleRevoke: appleRevoke,
      signInAsOffered: signInAsOffered,
      signInMethods: signInMethods,
      profiles: profiles,
      crew: crew,
      events: events,
      circles: circles,
      polls: polls,
      limits: limits,
      groupLimits: groupLimits,
      groupPlus: groupPlus,
      groupThemes: groupThemes,
      groupThemeMemory: groupThemeMemory,
      passes: passes,
      nudgeVoices: nudgeVoices,
      plusStore: plusStore,
      share: share,
      santa: santa,
      nudges: nudges,
      inbox: inbox,
      links: links,
      maps: maps,
      calendar: calendar,
      clock: clock,
      timeZone: timeZone,
      zoneName: zoneName,
      ids: ids,
      pushPermission: pushPermission,
      notifyAsk: notifyAsk,
      devices: devices,
      pushMessages: pushMessages,
      blocks: blocks,
      reports: reports,
      photoPicker: photoPicker,
      groupPhotos: groupPhotos,
      profilePhotos: profilePhotos,
      profilePhotoStore: profilePhotoStore,
      chat: chat,
      headcounts: headcounts,
      chatPolls: chatPolls,
      chatCards: chatCards,
      chatOutbox: chatOutbox,
      chatCopies: chatCopies,
      online: online,
      money: money,
      splits: splits,
      passSplits: passSplits,
      eventPhotos: eventPhotos,
      photoImages: photoImages,
      photoShrinker: photoShrinker,
      birthdays: birthdays,
      wishlists: wishlists,
      chipIns: chipIns,
      waiting: waiting,
      autoNudges: autoNudges,
      calendarFeed: calendarFeed,
      calendarSubscriber: calendarSubscriber,
      settings: settings,
      account: account,
      helpMail: helpMail,
      settingsLinks: settingsLinks,
      you: you,
      incomingLinks: incomingLinks,
      pendingInviteAtStart: pendingInviteAtStart,
      seenInviteAtStart: seenInviteAtStart,
      invitePreviews: invitePreviews,
      savedPlans: savedPlans,
      recentPlaces: recentPlaces,
      placesMemory: placesMemory,
      groups: groups,
      oneOffs: oneOffs,
      lastGroup: lastGroup,
      savedGroups: savedGroups,
      textScale: textScale,
      overrides: overrides,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Sets the test's screen to [phone]'s size and safe areas until the test
/// ends.
void usePhone(WidgetTester tester, Phone phone) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = phone.size
    ..padding = phone.safeArea
    ..viewPadding = phone.safeArea;
  addTearDown(tester.view.reset);
}

/// The whole app on fakes, as [pumpApp] pumps it, for a test that puts it
/// in a tree of its own: several friends' phones side by side, say
/// (`test/support/friend_phones.dart`). Each argument is as [pumpApp]'s.
Widget appOnFakes({
  required FakeAuth auth,
  FakeSignInAs? signInAs,
  FakeEmailCodeSignIn? emailSignIn,
  CaptchaTokens? captchaTokens,
  FakeAppleSignIn? appleSignIn,
  FakeAppleRevoke? appleRevoke,
  bool signInAsOffered = true,
  List<SignInMethod>? signInMethods,
  FakeProfileRepository? profiles,
  FakeCrewRepository? crew,
  FakeEventsRepository? events,
  FakeCirclesRepository? circles,
  FakePollsRepository? polls,
  FakeLimitsRepository? limits,
  FakeGroupLimitsRepository? groupLimits,
  GroupPlusMemory? groupPlus,
  FakeGroupThemeRepository? groupThemes,
  MemoryGroupThemes? groupThemeMemory,
  FakePassRepository? passes,
  FakeNudgeVoiceRepository? nudgeVoices,
  PlusStore? plusStore,
  FakeShareSheet? share,
  FakeSantaRepository? santa,
  FakeNudgeRepository? nudges,
  FakeInboxRepository? inbox,
  FakeLinkOpener? links,
  FakeMapsOpener? maps,
  FakeCalendarAdder? calendar,
  Clock? clock,
  PhoneTimeZone? timeZone,
  FakeZoneName? zoneName,
  IdMaker? ids,
  FakePushPermission? pushPermission,
  FakeNotifyAskStore? notifyAsk,
  FakeDeviceRepository? devices,
  PushMessages? pushMessages,
  FakeBlocksRepository? blocks,
  FakeReportsRepository? reports,
  FakePhotoPicker? photoPicker,
  FakeGroupPhotoStore? groupPhotos,
  Map<String, String>? profilePhotos,
  ProfilePhotoStore? profilePhotoStore,
  FakeChatRepository? chat,
  FakeHeadcountRepository? headcounts,
  FakeChatPollRepository? chatPolls,
  ChatCardsRepository? chatCards,
  FakeChatOutbox? chatOutbox,
  FakeChatThreadCopies? chatCopies,
  FakeOnlineStatus? online,
  FakeMoneyRepository? money,
  FakeSplitRepository? splits,
  FakePassSplitRepository? passSplits,
  FakeEventPhotos? eventPhotos,
  ImageProvider Function(Uri link)? photoImages,
  PhotoShrinker? photoShrinker,
  FakeBirthdayRepository? birthdays,
  FakeWishlistRepository? wishlists,
  FakeChipInRepository? chipIns,
  FakeWaitingRepository? waiting,
  FakeAutoNudgesRepository? autoNudges,
  FakeCalendarFeedRepository? calendarFeed,
  FakeCalendarSubscriber? calendarSubscriber,
  FakeSettingsRepository? settings,
  FakeAccountRepository? account,
  FakeHelpMail? helpMail,
  SettingsLinks? settingsLinks,
  FakeYouRepository? you,
  IncomingLinks? incomingLinks,
  String? pendingInviteAtStart,
  String? seenInviteAtStart,
  InviteRepository? invitePreviews,
  FakeSavedPlansStore? savedPlans,
  FakeRecentPlacesRepository? recentPlaces,
  MemoryPlacesMemory? placesMemory,
  FakeGroupsRepository? groups,
  FakeOneOffsRepository? oneOffs,
  FakeLastGroupStore? lastGroup,
  FakeSavedGroupsStore? savedGroups,
  double textScale = 1,
  List<Override> overrides = const [],
}) {
  final now = clock ?? FakeClock(testToday);
  final theChat =
      chat ??
      FakeChatRepository(
        caller: () => auth.current?.id,
        now: () => now.now().toUtc(),
      );
  final theCrew =
      crew ??
      FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
        clock: now,
      );
  final theEvents =
      events ??
      FakeEventsRepository.forCrew(
        theCrew,
        caller: () => auth.current?.id,
        clock: now,
        zone: timeZone ?? const SystemTimeZone(),
      );
  final thePhotos = eventPhotos ?? FakeEventPhotos();
  return ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(auth),
      signInAsProvider.overrideWithValue(signInAs ?? FakeSignInAs()),
      signInAsOfferedProvider.overrideWithValue(signInAsOffered),
      emailCodeSignInProvider.overrideWithValue(
        emailSignIn ?? FakeEmailCodeSignIn(),
      ),
      if (captchaTokens != null)
        captchaTokensProvider.overrideWithValue(captchaTokens),
      appleSignInProvider.overrideWithValue(appleSignIn ?? FakeAppleSignIn()),
      appleRevokeProvider.overrideWithValue(appleRevoke ?? FakeAppleRevoke()),
      if (signInMethods != null)
        signInMethodsProvider.overrideWithValue(signInMethods),
      profileRepositoryProvider.overrideWithValue(
        profiles ?? FakeProfileRepository.everyone(),
      ),
      crewRepositoryProvider.overrideWithValue(theCrew),
      eventsRepositoryProvider.overrideWithValue(theEvents),
      pollsRepositoryProvider.overrideWithValue(
        polls ?? FakePollsRepository(theEvents),
      ),
      limitsRepositoryProvider.overrideWithValue(
        limits ?? FakeLimitsRepository(),
      ),
      groupLimitsRepositoryProvider.overrideWithValue(
        groupLimits ?? FakeGroupLimitsRepository(),
      ),
      groupPlusMemoryProvider.overrideWithValue(groupPlus ?? MemoryGroupPlus()),
      ...groupThemeOverrides,
      ...everyGroupWearsOverrides(),
      groupThemeRepositoryProvider.overrideWithValue(
        groupThemes ?? FakeGroupThemeRepository(),
      ),
      groupThemeMemoryProvider.overrideWithValue(
        groupThemeMemory ?? MemoryGroupThemes(),
      ),
      if (groupThemeMemory != null)
        groupThemesAtStartProvider.overrideWithValue(groupThemeMemory.kept),
      passRepositoryProvider.overrideWithValue(passes ?? FakePassRepository()),
      nudgeVoiceRepositoryProvider.overrideWithValue(
        nudgeVoices ?? FakeNudgeVoiceRepository(),
      ),
      if (plusStore != null) plusStoreProvider.overrideWithValue(plusStore),
      phonePlusStoreProvider.overrideWith((ref) => phoneStoreWithNothing()),
      shareSheetProvider.overrideWithValue(share ?? FakeShareSheet()),
      if (santa != null) santaRepositoryProvider.overrideWithValue(santa),
      nudgeRepositoryProvider.overrideWithValue(
        nudges ?? FakeNudgeRepository(),
      ),
      inboxRepositoryProvider.overrideWithValue(
        inbox ?? FakeInboxRepository(clock: now),
      ),
      linkOpenerProvider.overrideWithValue(links ?? FakeLinkOpener()),
      mapsOpenerProvider.overrideWithValue(maps ?? FakeMapsOpener()),
      calendarAdderProvider.overrideWithValue(calendar ?? FakeCalendarAdder()),
      clockProvider.overrideWithValue(now),
      if (timeZone != null) phoneTimeZoneProvider.overrideWithValue(timeZone),
      phoneZoneNameProvider.overrideWithValue(zoneName ?? FakeZoneName()),
      idMakerProvider.overrideWithValue(ids ?? FakeIdMaker()),
      pushPermissionProvider.overrideWithValue(
        pushPermission ?? FakePushPermission(),
      ),
      notifyAskStoreProvider.overrideWithValue(
        notifyAsk ?? FakeNotifyAskStore(),
      ),
      deviceRepositoryProvider.overrideWithValue(
        devices ?? FakeDeviceRepository(),
      ),
      if (pushMessages != null)
        pushMessagesProvider.overrideWithValue(pushMessages),
      blocksRepositoryProvider.overrideWithValue(
        blocks ?? FakeBlocksRepository(),
      ),
      reportsRepositoryProvider.overrideWithValue(
        reports ?? FakeReportsRepository(),
      ),
      photoPickerProvider.overrideWithValue(photoPicker ?? FakePhotoPicker()),
      groupPhotoStoreProvider.overrideWithValue(
        groupPhotos ?? FakeGroupPhotoStore(),
      ),
      profilePhotoStoreProvider.overrideWithValue(
        profilePhotoStore ?? FakeProfilePhotoStore(),
      ),
      profilePhotoPathsProvider.overrideWith(
        (ref) async => {...?profilePhotos},
      ),
      photoImageMakerProvider.overrideWithValue(photoImages ?? TestPhoto.new),
      chatRepositoryProvider.overrideWithValue(theChat),
      headcountRepositoryProvider.overrideWithValue(
        headcounts ??
            FakeHeadcountRepository(
              chat: theChat,
              events: theEvents,
              caller: () => auth.current?.id,
              now: () => now.now().toUtc(),
            ),
      ),
      chatPollRepositoryProvider.overrideWithValue(
        chatPolls ??
            FakeChatPollRepository(
              chat: theChat,
              caller: () => auth.current?.id,
              now: () => now.now().toUtc(),
            ),
      ),
      chatCardsRepositoryProvider.overrideWithValue(
        chatCards ??
            FakeLiveChatCards(
              events: theEvents,
              crew: theCrew,
              caller: () => auth.current?.id,
            ),
      ),
      chatOutboxProvider.overrideWithValue(chatOutbox ?? FakeChatOutbox()),
      chatThreadCopiesProvider.overrideWithValue(
        chatCopies ?? FakeChatThreadCopies(),
      ),
      // No phone preferences in a test: Home's saved plans stay in memory.
      savedPlansStoreProvider.overrideWithValue(
        savedPlans ?? FakeSavedPlansStore(),
      ),
      // The Where sheet's recent places are the fake events' own, and
      // what the phone keeps of them stays in memory (places-1).
      recentPlacesRepositoryProvider.overrideWithValue(
        recentPlaces ??
            FakeRecentPlacesRepository(
              events: theEvents,
              caller: () => auth.current?.id,
            ),
      ),
      placesMemoryProvider.overrideWithValue(
        placesMemory ?? MemoryPlacesMemory(),
      ),
      circlesRepositoryProvider.overrideWithValue(
        circles ?? FakeCirclesRepository(caller: () => auth.current?.id),
      ),
      oneOffsRepositoryProvider.overrideWithValue(
        oneOffs ?? FakeOneOffsRepository(caller: () => auth.current?.id),
      ),
      groupsRepositoryProvider.overrideWithValue(
        groups ?? FakeGroupsRepository(theCrew, caller: () => auth.current?.id),
      ),
      lastGroupStoreProvider.overrideWithValue(
        lastGroup ?? FakeLastGroupStore(),
      ),
      savedGroupsStoreProvider.overrideWithValue(
        savedGroups ?? FakeSavedGroupsStore(),
      ),
      onlineStatusProvider.overrideWithValue(online ?? FakeOnlineStatus()),
      moneyRepositoryProvider.overrideWithValue(
        money ?? FakeMoneyRepository(me: () => auth.current?.id, now: now.now),
      ),
      splitRepositoryProvider.overrideWithValue(
        splits ?? FakeSplitRepository(),
      ),
      eventPhotosRepositoryProvider.overrideWithValue(thePhotos),
      eventPhotoStoreProvider.overrideWithValue(FakeEventPhotoStore(thePhotos)),
      passSplitRepositoryProvider.overrideWithValue(
        passSplits ?? FakePassSplitRepository(),
      ),
      photoShrinkerProvider.overrideWithValue(
        photoShrinker ?? FakePhotoShrinker(),
      ),
      birthdayRepositoryProvider.overrideWithValue(
        birthdays ??
            FakeBirthdayRepository(
              caller: () => auth.current?.id,
              now: now.now,
            ),
      ),
      wishlistRepositoryProvider.overrideWithValue(
        wishlists ?? FakeWishlistRepository(caller: () => auth.current?.id),
      ),
      chipInRepositoryProvider.overrideWithValue(
        chipIns ??
            FakeChipInRepository(caller: () => auth.current?.id, now: now.now),
      ),
      waitingRepositoryProvider.overrideWithValue(
        waiting ?? FakeWaitingRepository(now: now.now),
      ),
      autoNudgesRepositoryProvider.overrideWithValue(
        autoNudges ?? FakeAutoNudgesRepository(),
      ),
      calendarFeedRepositoryProvider.overrideWithValue(
        calendarFeed ?? FakeCalendarFeedRepository(),
      ),
      calendarSubscriberProvider.overrideWithValue(
        calendarSubscriber ?? FakeCalendarSubscriber(),
      ),
      settingsRepositoryProvider.overrideWithValue(
        settings ?? FakeSettingsRepository(),
      ),
      accountRepositoryProvider.overrideWithValue(
        account ?? FakeAccountRepository(),
      ),
      helpMailProvider.overrideWithValue(helpMail ?? FakeHelpMail()),
      if (settingsLinks != null)
        settingsLinksProvider.overrideWithValue(settingsLinks),
      youRepositoryProvider.overrideWithValue(
        you ?? FakeYouRepository(caller: () => auth.current?.id),
      ),
      if (incomingLinks != null)
        incomingLinksProvider.overrideWithValue(incomingLinks),
      pendingInviteAtStartProvider.overrideWithValue(pendingInviteAtStart),
      seenInviteAtStartProvider.overrideWithValue(seenInviteAtStart),
      // No phone preferences in a test: the seen invite stays in memory.
      seenInviteStoreProvider.overrideWithValue(MemoryInviteStore()),
      // So does a guest link waiting to be claimed (Sprint 17).
      pendingGuestClaimStoreProvider.overrideWithValue(MemoryGuestClaimStore()),
      if (invitePreviews != null)
        inviteRepositoryProvider.overrideWithValue(invitePreviews),
      // Anything else a test tells, as the launch's checks (Sprint 15).
      ...overrides,
    ],
    child: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: const App(),
      ),
    ),
  );
}

/// [label] in the tab bar.
Finder tabBarLabel(String label) =>
    find.descendant(of: find.byType(AppTabBar), matching: find.text(label));

/// [text] in a top bar.
Finder topBarText(String text) =>
    find.descendant(of: find.byType(AppTopBar), matching: find.text(text));
