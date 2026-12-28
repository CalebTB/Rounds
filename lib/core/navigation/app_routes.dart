import 'expense_back.dart';

/// Every place's path, in one list. The tabs' order and icons are in
/// `app_tabs.dart`.
abstract final class AppRoutes {
  static const home = '/home';
  static const events = '/events';
  static const crew = '/crew';

  /// The Money tab (MvpMoney, Sprint 10).
  static const money = '/money';

  /// Inside a one-off (Sprint 17): its own four tabs, Event, Guests, Money
  /// and Settings, under this root, shown while one is picked in the group
  /// selector (`currentOneOffIdProvider`). The one-off isn't in the path:
  /// it is the one picked.
  static const oneOff = '/one-off';

  /// A one-off's Event tab: its event page (V2OneOffInside).
  static const oneOffEvent = '$oneOff/event';

  /// A one-off's Guests tab (V2OneOffGuests).
  static const oneOffGuests = '$oneOff/guests';

  /// A one-off's Money tab (V2OneOffMoney).
  static const oneOffMoney = '$oneOff/money';

  /// A one-off's Settings tab (V2OneOffSettings).

  /// Notifications pushed by the bell inside a one-off, over its Event
  /// tab.
  static const oneOffNotifications = '$oneOffEvent/$notificationsSegment';

  /// Whether [location] is inside a one-off's tabs.
  static bool isOneOff(String location) =>
      location == oneOff || location.startsWith('$oneOff/');

  /// Whether [location] is inside a group's tabs: Home, Events, Crew or
  /// Money, or a page pushed in one.
  static bool isGroupTabs(String location) => [
    home,
    events,
    crew,
    money,
  ].any((root) => location == root || location.startsWith('$root/'));

  /// Welcome (MvpWelcome): where a signed-out person lands. Every place
  /// before sign-in is under it, so the back arrow and the back swipe
  /// return to it.
  static const welcome = '/welcome';

  /// Sign in (MvpEmail), pushed over Welcome by Continue with email.
  static const signIn = '$welcome/$signInSegment';

  /// Log in (MvpLogin), pushed over Welcome by Log in.
  static const logIn = '$welcome/$logInSegment';

  /// Check your email (MvpCode), pushed over Sign in by Send code. The
  /// address and when the code went come in its query (`CodeSent.query`).
  static const signInCode = '$signIn/$codeSegment';

  /// Check your email pushed over Log in.
  static const logInCode = '$logIn/$codeSegment';

  /// "Sign in as" a test person, pushed over Welcome by its quiet link: in
  /// development and profile builds only (Sprint 4, decision 11).
  static const signInAs = '$welcome/$signInAsSegment';

  /// "You've been signed out" (MvpSysSignedOut), when a session lapsed
  /// (decision 6). Outside Welcome: nothing is under it.
  static const signedOut = '/signed-out';

  /// No connection (MvpSysOffline), when the app starts offline with no
  /// plans saved on the phone (Sprint 15). Outside the tabs and Welcome.
  static const noConnection = '/no-connection';

  /// Update required (MvpSysUpdate), when this build is below the server's
  /// minimum (Sprint 15). Outside the tabs and Welcome; it can't be closed.
  static const updateRequired = '/update-required';

  /// Whether [location] is one of the places before sign-in: Welcome, what
  /// is pushed over it, the signed-out screen, and the sign-in screens
  /// pushed over an invite link (Sprint 13).
  static bool beforeSignIn(String location) =>
      location == welcome ||
      location.startsWith('$welcome/') ||
      location == signedOut ||
      isInviteSignIn(location);

  /// Where a signed-in person waits while the app finds out whether they
  /// have a profile and a group. Outside the tabs.
  static const setup = '/setup';

  /// Your profile: step 1 of 3. Outside the tabs, with no tab bar.
  static const profile = '/profile';

  /// Join or start a group, step 3 of 3, on its own: a cold start for
  /// someone with a profile and no group. Nothing is under it and it is the
  /// only step left, so it has no back arrow, and the phone's own back
  /// leaves the app (decision 17).
  static const join = '/join';

  /// Join or start a group pushed over Pay links by its Skip or Continue,
  /// in the same visit as Your profile under it (Motion 10; Sprint 10). Its
  /// back arrow returns to Pay links.
  static const joinAfterProfile = '$payLinksAfterProfile/$joinSegment';

  /// Start or join another group (Sprint 16), risen over the tabs from the
  /// bottom of the group selector, with a way back. You land in the new
  /// group.
  static const groupAdd = '/group-add';

  /// Make it a round's New group (V2RoundGroup, Sprint 17), risen over a
  /// finished one-off's tabs from its sheet, for the one-off with
  /// [eventId]. Start the group lands in the new group.
  static String makeRound(String eventId) => '$makeRoundRoot/$eventId';

  /// The part of [makeRound] before the event's id.
  static const makeRoundRoot = '/round';

  /// [makeRound]'s path, for the router.
  static const makeRoundPattern = '$makeRoundRoot/:$eventIdParameter';

  /// Where a guest link opened in the app with its guest token is used
  /// (Sprint 17): the claim, then "You're in" (V2GuestApp). The setup gate
  /// sends a signed-in person here while a claim waits
  /// (`PendingGuestClaim`).
  static const guestClaiming = '/guest-claiming';

  /// "Answered an invite on the web?" (Sprint 18), pushed over Your
  /// profile with no tab bar, as Sign in is: its email step, then its code
  /// step ([webAnswersCode]) with the address in [emailQuery].
  static const webAnswers = '/web-answers';

  /// [webAnswers]' code step.
  static const webAnswersCode = '$webAnswers/$codeSegment';

  /// The address a code went to, on [webAnswersCode].
  static const emailQuery = 'email';

  /// Invite to group, pushed inside the Crew tab and keeping the tab bar
  /// (decision 1), with back to Crew.
  static const crewInvite = '$crew/$inviteSegment';

  /// Invite to group pushed inside the tab it was opened from, keeping the
  /// tab bar: Home's Invite buttons push it over Home, with back to Home,
  /// so the Crew tab never shows on the way (Caleb, Dec 5).
  static String inviteOn(String tabRoot) => '$tabRoot/$inviteSegment';

  /// Group settings (MvpManage, MvpManageMember), pushed inside the Crew
  /// tab from the group card, keeping the tab bar. Its back button reads
  /// Crew.
  static const crewManage = '$crew/$manageSegment';

  /// A member's profile (MvpMember), pushed inside the Crew tab from their
  /// row, keeping the tab bar. Its back button reads Crew.
  static String crewMember(String personId) => '$crew/$memberSegment/$personId';

  /// A circle (V2Circle), pushed inside the Crew tab from its tile,
  /// keeping the tab bar. Its back button reads Crew (Sprint 16.5).
  static String crewCircle(String circleId) => '$crew/$circleSegment/$circleId';

  /// The part of [crewCircle] before the circle's id.
  static const circleSegment = 'circle';

  /// The name of the circle's id in [circlePattern] and
  /// [editCirclePattern].
  static const circleIdParameter = 'circleId';

  /// The group's id in [crewChatPattern].
  static const groupIdParameter = 'groupId';

  /// [crewCircle] for the router, inside the Crew tab.
  static const circlePattern = '$circleSegment/:$circleIdParameter';

  /// New circle (V2CircleNew): full screen, outside the tabs, with no tab
  /// bar, rising over Crew with Cancel, as Create event does.
  static const newCircle = '/new-circle';

  /// Edit circle: New circle's form, filled in, for whoever started it.
  /// Full screen, outside the tabs, with no tab bar.
  static String editCircle(String circleId) => '/edit-circle/$circleId';

  /// [editCircle]'s path, for the router.
  static const editCirclePattern = '/edit-circle/:$circleIdParameter';

  /// Allow notifications (MvpNotify): once per phone, after Join or start a
  /// group, or at the next open for someone set up before Sprint 6.
  /// Outside the tabs, with no tab bar. Both its buttons lead to Home.
  static const notify = '/notify';

  /// Notifications (MvpInbox), pushed inside the Home tab by the bell,
  /// keeping the tab bar. Its back button reads Home.
  static const notifications = '$home/$notificationsSegment';

  /// The last part of [notifications], for the router.
  static const notificationsSegment = 'notifications';

  /// Create event: full screen, outside the tabs, with no tab bar ("Create
  /// and Edit hide the tab bar").
  static const newEvent = '/new-event';

  /// Create event for a circle (V2CircleCreate), from a circle's "New
  /// event for …": [newEvent] with the circle in the query, its Who's it
  /// for set to that circle.
  static String newEventFor(String circleId) => '$newEvent?circle=$circleId';

  /// Start a poll (MvpPollNew), from the New event sheet's Poll the group:
  /// full screen, outside the tabs, with no tab bar ("The poll form hides
  /// the tab bar"), as Create event is.
  static const newPoll = '/new-poll';

  /// Edit profile (MvpYouEdit): full screen, outside the tabs, with no tab
  /// bar, rising over Your profile with Cancel and Save, as Create event
  /// does (Sprint 11).
  static const editProfile = '/edit-profile';

  /// Edit event, from the host's More menu: full screen, outside the tabs,
  /// with no tab bar.
  static String editEvent(String eventId) => '/edit-event/$eventId';

  /// The event page, pushed inside the tab it was opened from, [home] or
  /// [events], keeping the tab bar ("event detail … keep[s] it"). Its back
  /// button reads that tab.
  static String eventOn(String tabRoot, String eventId) =>
      '$tabRoot/$eventSegment/$eventId';

  /// An event opened on its Photos page rather than its Details
  /// (V2PhotosAll, photos-1), pushed inside [tabRoot] as [eventOn] is: from
  /// the album and, in `photos-2`, Home and the chat's ask.
  static String eventPhotosOn(String tabRoot, String eventId) =>
      '$tabRoot/$photosSegment/$eventId';

  /// The part of [eventPhotosOn] after the tab, before the event's id.
  static const photosSegment = 'photos';

  /// [eventPhotosOn]'s path under a tab, for the router.
  static const eventPhotosPattern = '$photosSegment/:$eventIdParameter';

  /// A group's album (V2Album, photos-1), pushed inside the tab it was
  /// opened from, keeping the tab bar: from Crew and from Group settings,
  /// which opens in every tab.
  static String albumOn(String tabRoot, String groupId) =>
      '$tabRoot/$albumSegment/$groupId';

  /// The part of [albumOn] after the tab, before the group's id.
  static const albumSegment = 'album';

  /// [albumOn]'s path under a tab, for the router.
  static const albumPattern = '$albumSegment/:$groupIdParameter';

  /// One photo, full screen (V2PhotoOpen, photos-1), over everything, the
  /// tab bar and a chat included. Open it with `openPhoto`.
  static String photo({required String eventId, required String photoId}) =>
      '$photoRoot/$eventId/$photoId';

  /// What every [photo] starts with.
  static const photoRoot = '/photo';

  /// [photo]'s path, for the router.
  static const photoPattern =
      '$photoRoot/:$eventIdParameter/:$photoIdParameter';

  /// The name of the photo's id in [photoPattern].
  static const photoIdParameter = 'photoId';

  /// Search in the group [groupId] (V2SearchEmpty, search-1): full screen,
  /// outside the tabs, with no tab bar, over the screen its magnifying
  /// glass is on. A page a result opens sits under this path
  /// (`eventOn(search(id), eventId)`), over the search.
  static String search(String groupId) => '$searchRoot/$groupId';

  /// What every [search] starts with.
  static const searchRoot = '/search';

  /// [search]'s path, for the router.
  static const searchPattern = '$searchRoot/:$groupIdParameter';

  /// Which screen's glass opened [search]: its results lead with that
  /// screen's kind (plan, Decided 15).
  static const searchFromQuery = 'from';

  /// Whether the page at [location] sits over a search.
  static bool isOverSearch(String location) =>
      location.startsWith('$searchRoot/');

  /// The search the page at [location] sits over.
  static String searchOf(String location) {
    final end = location.indexOf('/', searchRoot.length + 1);
    return end < 0 ? location : location.substring(0, end);
  }

  /// The chat a search result in the group [groupId] opens, on the message
  /// [messageId] (V2SearchFoundCrew, V2SearchFoundEvent), over that search:
  /// the chat of the event [eventId], or with none the crew chat.
  static String foundInChat(
    String groupId, {
    required String messageId,
    String? eventId,
  }) => Uri(
    path: eventId == null
        ? crewChatOn(search(groupId), groupId)
        : chatOn(search(groupId), eventId),
    queryParameters: {foundMessageQuery: messageId},
  ).toString();

  /// The message a chat opens on, in [foundInChat]; a chat without it
  /// opens on its newest.
  static const foundMessageQuery = 'at';

  /// The name of the group's id in [foundCrewChatPattern]: not
  /// [groupIdParameter], which the search under it already uses.
  static const foundGroupIdParameter = 'foundGroupId';

  /// The crew chat's [foundInChat] path under [searchPattern], for the
  /// router.
  static const foundCrewChatPattern =
      '$crewChatSegment/:$foundGroupIdParameter';

  /// Whether the page at [location] sits over a crew chat, one a search
  /// result opened too.
  static bool isOverCrewChat(String location) =>
      location.contains('/$crewChatSegment/');

  /// Making a collage of an event's photos (V2CollagePick, photos-2): full
  /// screen, outside the tabs, with no tab bar, as a form is.
  static String collage(String eventId) => '$collageRoot/$eventId';

  /// What every [collage] starts with.
  static const collageRoot = '/collage';

  /// [collage]'s path, for the router.
  static const collagePattern = '$collageRoot/:$eventIdParameter';

  /// Buy Rounds+ for a group (V2PlusBuy; plus-1): full screen, rising over
  /// the tabs, with no tab bar.
  static String plusBuy(String groupId) => '$plusBuyRoot/$groupId';

  /// What every [plusBuy] starts with.
  static const plusBuyRoot = '/rounds-plus';

  /// [plusBuy]'s path, for the router.
  static const plusBuyPattern = '$plusBuyRoot/:$groupIdParameter';

  /// Your profile (MvpYou), pushed inside the tab it was opened from,
  /// keeping the tab bar: your initial in the top bar, or your own row on
  /// Crew (Sprint 11).
  static String youOn(String tabRoot) => '$tabRoot/$youSegment';

  /// Settings (MvpSettings), pushed over Your profile in the same tab.
  static String settingsOn(String tabRoot) =>
      '$tabRoot/$youSegment/$settingsSegment';

  /// Calendar feed (MvpCalFeed), pushed over Settings in the same tab.
  static String calendarFeedOn(String tabRoot) =>
      '$tabRoot/$youSegment/$settingsSegment/$calendarFeedSegment';

  /// App icon (V2AppIconPick; plus-2 Part B), pushed over Settings in the
  /// same tab.
  static String appIconOn(String tabRoot) =>
      '$tabRoot/$youSegment/$settingsSegment/$appIconSegment';

  /// Group settings (MvpManage) pushed over Your profile by its group card,
  /// in the same tab, so its back returns to Your profile.
  static String groupSettingsOn(String tabRoot) =>
      '${youOn(tabRoot)}/$manageSegment';

  /// Your groups (V2YouGroups) pushed over Your profile by its Your groups
  /// row, in the same tab, so its back returns to Your profile (Sprint 16).
  static String youGroupsOn(String tabRoot) =>
      '${youOn(tabRoot)}/$youGroupsSegment';

  /// The part of [youGroupsOn] after Your profile.
  static const youGroupsSegment = 'groups';

  /// One group's settings pushed over Your groups by its card, for any of
  /// the person's groups, without switching to it (Caleb, Sprint 16), so
  /// its back returns to Your groups.
  static String youGroupManageOn(String tabRoot, String groupId) =>
      '${youGroupsOn(tabRoot)}/$groupId';

  /// The part of [youGroupManageOn] after Your groups.
  static const youGroupManagePattern = ':groupId';

  /// Group settings pushed over Settings by the owner's "Open group
  /// settings" (Delete account), so its back returns to Settings.
  static String groupSettingsOverSettingsOn(String tabRoot) =>
      '${settingsOn(tabRoot)}/$manageSegment';

  /// The part of [youOn] after the tab.
  static const youSegment = 'you';

  /// The part of [settingsOn] after Your profile.
  static const settingsSegment = 'settings';

  /// The part of [calendarFeedOn] after Settings.
  static const calendarFeedSegment = 'calendar';

  /// The part of [appIconOn] after Settings.
  static const appIconSegment = 'app-icon';

  /// An event's Secret Santa, pushed inside the tab its event page is in,
  /// [home] or [events], keeping the tab bar (MvpSantaEvent's card opens
  /// it). Its back button reads the event's title.
  static String santaOn(String tabRoot, String eventId) =>
      '$tabRoot/$santaSegment/$eventId';

  /// An event's guest list, pushed inside the tab its event page is in,
  /// [home] or [events], keeping the tab bar ("event detail, guest list
  /// and past event keep it"), from Who's coming's See all (MvpGuests). Its
  /// back button reads the event's title.
  static String guestsOn(String tabRoot, String eventId) =>
      '$tabRoot/$guestsSegment/$eventId';

  /// An event's Who hasn't (V2NudgeWho, nudges-1), pushed inside the tab its
  /// event page is in, keeping the tab bar, from the host's "Waiting on 4"
  /// in Who's coming. Its back button reads the event's title.
  static String waitingOn(String tabRoot, String eventId) =>
      '$tabRoot/$waitingSegment/$eventId';

  /// An event's Who hasn't over the chat at [chatLocation] ([chatOn] or
  /// [crewChatOn]'s path), from the host's row on that event's card in the
  /// chat (Chat piece 6). Like the chat, it covers the tab bar, and Back
  /// returns to the chat.
  static String waitingOverChat(String chatLocation, String eventId) =>
      '$chatLocation/$waitingSegment/$eventId';

  /// A date poll's Everyone's answers (MvpPollGrid), pushed inside the tab
  /// its event page is in, [home] or [events], keeping the tab bar ("the
  /// vote, answers and host screens keep it"), from See everyone's
  /// answers. Its back button reads the event's title.
  static String answersOn(String tabRoot, String eventId) =>
      '$tabRoot/$answersSegment/$eventId';

  /// An event's chat (MvpChat), opened from the event page's Chat card in
  /// [home] or [events], or from a chat push. Its path is under that tab,
  /// but it covers the tab bar ("The tab bar is hidden and the message box
  /// sits above the keyboard"), as the event form does, sitting over the
  /// tabs rather than in the tab. Its back button reads the event's title.
  static String chatOn(String tabRoot, String eventId) =>
      '$tabRoot/$chatSegment/$eventId';

  /// A group's crew chat (V2CrewChat, Chat piece 2), opened from the Crew
  /// tab's crew chat card in [crew], or from a crew chat's push or bell
  /// row over [home]. Like [chatOn], its path is under that tab but it
  /// covers the tab bar, sitting over the tabs. Its back button reads
  /// "Crew".
  static String crewChatOn(String tabRoot, String groupId) =>
      '$tabRoot/$crewChatSegment/$groupId';

  /// An event's bring list (MvpBring), pushed inside the tab its event page
  /// is in, [home] or [events], keeping the tab bar, from the Bring list
  /// card on the event page or a `slot_removed` push.
  static String bringOn(String tabRoot, String eventId) =>
      '$tabRoot/$bringSegment/$eventId';

  /// The bring list of an event over its own chat at [chat] ([chatOn]'s
  /// path), from a grey line that names something on it (Motion 52). Like
  /// the chat, it covers the tab bar, and Back returns to the chat.
  /// [slotId], the thing the line names, comes in the query
  /// ([bringSlotQuery]) and glows once.
  static String bringOverChat(String chat, {required String slotId}) => Uri(
    path: '$chat/$bringSegment',
    queryParameters: {bringSlotQuery: slotId},
  ).toString();

  /// The query name of the thing [bringOverChat] was opened for.
  static const bringSlotQuery = 'slot';

  /// A cost over its event's chat at [chat] ([chatOn]'s path), from the
  /// grey line that names it (Motion 52): [expenseOn] under the chat's
  /// path, so a cost deleted from it closes it as it does in a tab. Its
  /// back reads "Chat".
  static String expenseOverChat(String chat, String expenseId) =>
      expenseOn(chat, expenseId, back: ExpenseBack.chat);

  /// Your wish list after the draw, pushed over the Secret Santa from its
  /// Your wish list row (MvpSantaMatch).
  static String santaWishOn(String tabRoot, String eventId) =>
      '${santaOn(tabRoot, eventId)}/$santaWishSegment';

  /// The last parts of the places under [welcome], for the router.
  static const signInSegment = 'email';
  static const logInSegment = 'log-in';
  static const codeSegment = 'code';
  static const signInAsSegment = 'sign-in-as';

  /// The last part of [joinAfterProfile], for the router.
  static const joinSegment = 'join';

  /// The last part of [crewInvite], for the router.
  static const inviteSegment = 'invite';

  /// The last part of [crewManage], for the router.
  static const manageSegment = 'manage';

  /// The theme picker (V2ThemePick; themes-1), pushed over the Group
  /// settings at [groupSettings], or over the pass page there, in its tab
  /// and for its group, so its back returns to where it was opened.
  static String groupThemeOver(String groupSettings) =>
      '$groupSettings/$groupThemeSegment';

  /// The part of [groupThemeOver] after Group settings.
  static const groupThemeSegment = 'theme';

  /// A group's Rounds+ pass (V2PlusPass; plus-1), pushed over the Group
  /// settings at [groupSettings], in its tab and for its group, so its back
  /// returns there.
  static String passOver(String groupSettings) => '$groupSettings/$passSegment';

  /// The part of [passOver] after Group settings.
  static const passSegment = 'pass';

  /// Nudge voice (V2NudgeVoice; plus-2), pushed over the Group settings at
  /// [groupSettings] as [passOver] is.
  static String nudgeVoiceOver(String groupSettings) =>
      '$groupSettings/$nudgeVoiceSegment';

  /// The part of [nudgeVoiceOver] after Group settings.
  static const nudgeVoiceSegment = 'nudge-voice';

  /// The part of [crewMember] before the person's id.
  static const memberSegment = 'member';

  /// The name of the person's id in [memberPattern].
  static const personIdParameter = 'personId';

  /// [crewMember] for the router, inside the Crew tab.
  static const memberPattern = '$memberSegment/:$personIdParameter';

  /// The part of [eventOn] after the tab, for the router.
  static const eventSegment = 'event';

  /// The name of the event's id in [eventPattern].
  static const eventIdParameter = 'eventId';

  /// [eventOn]'s path under a tab, for the router.
  static const eventPattern = '$eventSegment/:$eventIdParameter';

  /// The part of [santaOn] after the tab, before the event's id.
  static const santaSegment = 'santa';

  /// [santaOn]'s path under a tab, for the router.
  static const santaPattern = '$santaSegment/:$eventIdParameter';

  /// The part of [guestsOn] after the tab, before the event's id.
  static const guestsSegment = 'guests';

  /// [guestsOn]'s path under a tab, for the router.
  static const guestsPattern = '$guestsSegment/:$eventIdParameter';

  /// The part of [waitingOn] after the tab, before the event's id.
  static const waitingSegment = 'waiting';

  /// [waitingOn]'s path under a tab, for the router.
  static const waitingPattern = '$waitingSegment/:$eventIdParameter';

  /// The name of a card's event's id in [waitingOverEventChatPattern]: not
  /// [eventIdParameter], which the event's chat under it already uses for
  /// its own event.
  static const cardEventIdParameter = 'cardEventId';

  /// [waitingOverChat]'s path under an event's chat, for the router.
  static const waitingOverEventChatPattern =
      '$waitingSegment/:$cardEventIdParameter';

  /// The part of [answersOn] after the tab, before the event's id.
  static const answersSegment = 'answers';

  /// [answersOn]'s path under a tab, for the router.
  static const answersPattern = '$answersSegment/:$eventIdParameter';

  /// The part of [bringOn] after the tab, before the event's id.
  static const bringSegment = 'bring';

  /// [bringOn]'s path under a tab, for the router.
  static const bringPattern = '$bringSegment/:$eventIdParameter';

  /// A birthday plan (V2BdayPlan, bday-1), pushed inside the tab it was
  /// opened from, keeping the tab bar (Motion 10): [crew] from a Birthdays
  /// tile or a friend's profile, [home] from Home's card, a push or the
  /// bell. Its back button reads that tab's or screen's name. Part B builds
  /// the page.
  static String birthdayPlan(String tabRoot, String planId) =>
      '$tabRoot/$birthdayPlanSegment/$planId';

  /// The part of [birthdayPlan] after the tab, before the plan's id.
  static const birthdayPlanSegment = 'birthday-plan';

  /// The name of the plan's id in [birthdayPlanPattern].
  static const planIdParameter = 'planId';

  /// [birthdayPlan]'s path under a tab, for the router.
  static const birthdayPlanPattern = '$birthdayPlanSegment/:$planIdParameter';

  /// Sign the group card (V2BdayCard, V2BdayCardSigned, bday-1), pushed
  /// over the birthday plan in [tabRoot] from its Group card row, or from
  /// Home's last-call card's Sign the card, keeping the tab bar (Motion
  /// 10). Its back button reads "Birthday plan". Part C builds the page.
  static String birthdaySign(String tabRoot, String planId) =>
      '${birthdayPlan(tabRoot, planId)}/$birthdaySignSegment';

  /// [birthdaySign]'s path under [birthdayPlanPattern], for the router.
  static const birthdaySignSegment = 'sign';

  /// The part of [chatOn] after the tab, before the event's id.
  static const chatSegment = 'chat';

  /// [chatOn]'s path under a tab, for the router.
  static const chatPattern = '$chatSegment/:$eventIdParameter';

  /// The event's chat, [chatOn]'s path, that the page at [location] is
  /// over: [bringOverChat] or [expenseOverChat].
  static String eventChatOf(String location) {
    final id = location.indexOf('/$chatSegment/') + chatSegment.length + 2;
    final end = location.indexOf('/', id);
    return end < 0 ? location : location.substring(0, end);
  }

  /// The tab root that the crew chat in [location], [crewChatOn]'s path or
  /// a page's over it, sits under: Crew or Home. Crew when [location] has
  /// no crew chat.
  static String crewChatTabOf(String location) {
    final at = location.indexOf('/$crewChatSegment/');
    return at < 0 ? crew : location.substring(0, at);
  }

  /// The part of [crewChatOn] after the tab, before the group's id.
  static const crewChatSegment = 'crew-chat';

  /// [crewChatOn]'s path under a tab, for the router.
  static const crewChatPattern = '$crewChatSegment/:$groupIdParameter';

  /// The last part of [santaWishOn], for the router.
  static const santaWishSegment = 'wish';

  /// [editEvent]'s path, for the router.
  static const editEventPattern = '/edit-event/:$eventIdParameter';

  /// Your pay links (MvpPay): step 2 of 3, pushed over Your profile by its
  /// Continue (Sprint 10). Skip and Continue push Join or start over it.
  static const payLinksAfterProfile = '$profile/$payLinksSegment';

  /// The last part of [payLinksAfterProfile], for the router.
  static const payLinksSegment = 'pay-links';

  /// Add expense (MvpExpenseNew): full screen, outside the tabs, with no
  /// tab bar ("Add expense is a form with the tab bar hidden"). Opened from
  /// an event, the event's id comes in the query ([eventQuery]) and is
  /// filled in.
  static String newExpense({String? eventId}) => eventId == null
      ? newExpensePattern
      : Uri(
          path: newExpensePattern,
          queryParameters: {eventQuery: eventId},
        ).toString();

  /// [newExpense]'s path, for the router.
  static const newExpensePattern = '/new-expense';

  /// The query name of the event Add expense opens with.
  static const eventQuery = 'event';

  /// Change an expense, from its payer's Expense screen: Add expense's
  /// form, filled in, full screen with no tab bar.
  static String editExpense(String expenseId) => '/edit-expense/$expenseId';

  /// The name of the cost's id in the expense patterns.
  static const expenseIdParameter = 'expenseId';

  /// [editExpense]'s path, for the router.
  static const editExpensePattern = '/edit-expense/:$expenseIdParameter';

  /// Split the cost (V2CostSplit, money-1): full screen, outside the tabs,
  /// with no tab bar, rising as Add expense does (Motion 10). [eventId] is
  /// the event whose cost is split; [amountCents] and [note], when given,
  /// fill in the total and what it was for, as a chat message's Split it
  /// will (Chat piece 4). Who came goes with the push as its `extra` (a
  /// `List<CamePerson>`); without it, it is read from the host's offers.
  static String split(String eventId, {int? amountCents, String? note}) {
    final query = {
      if (amountCents != null) amountQuery: '$amountCents',
      noteQuery: ?note,
    };
    return Uri(
      path: '$splitRoot/$eventId',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// The start of [split]'s path.
  static const splitRoot = '/split';

  /// [split]'s path, for the router.
  static const splitPattern = '$splitRoot/:$eventIdParameter';

  /// The query name of the total, in whole cents, Split the cost opens
  /// with.
  static const amountQuery = 'amount';

  /// The query name of what it was for, Split the cost opens with.
  static const noteQuery = 'note';

  /// A cost's Expense screen (MvpExpense), pushed inside the tab it was
  /// opened from: [money] (Activity), or [home] or [events] (the event
  /// page's Costs card), keeping the tab bar. [back], when given, says
  /// what its back button names, in the query ([expenseBackQuery]).
  static String expenseOn(
    String tabRoot,
    String expenseId, {
    ExpenseBack? back,
  }) {
    final path = '$tabRoot/$expenseSegment/$expenseId';
    return back == null
        ? path
        : Uri(
            path: path,
            queryParameters: {expenseBackQuery: back.wire},
          ).toString();
  }

  /// The query name of what an Expense screen's back names.
  static const expenseBackQuery = 'back';

  /// The part of [expenseOn] after the tab, before the cost's id.
  static const expenseSegment = 'expense';

  /// [expenseOn]'s path under a tab, for the router.
  static const expensePattern = '$expenseSegment/:$expenseIdParameter';

  /// Settle up with a person (MvpSettle): what you owe them, pushed inside
  /// the tab it was opened from ([money], [home] or [crew]), keeping the
  /// tab bar.
  static String settleOn(String tabRoot, String personId) =>
      '$tabRoot/$settleSegment/$personId';

  /// The part of [settleOn] after the tab, before the person's id.
  static const settleSegment = 'settle';

  /// [settleOn]'s path under a tab, for the router.
  static const settlePattern = '$settleSegment/:$personIdParameter';

  /// Owed to you by a person (MvpOwed), pushed inside the tab it was
  /// opened from ([money], [home] or [crew]), keeping the tab bar.
  static String owedOn(String tabRoot, String personId) =>
      '$tabRoot/$owedSegment/$personId';

  /// The part of [owedOn] after the tab, before the person's id.
  static const owedSegment = 'owed';

  /// [owedOn]'s path under a tab, for the router.
  static const owedPattern = '$owedSegment/:$personIdParameter';

  /// An invite link (Sprint 13, MvpInvite and its states): what
  /// `rounds://join/<code>` and `<domain>/join/<code>` open. Open signed in
  /// or out, and outside the tabs; the setup gate lets it be until Join is
  /// tapped.
  static String inviteLink(String code) => '$inviteLinkRoot/$code';

  /// The part of [inviteLink] before the code, for the router and
  /// [isInviteLink].
  static const inviteLinkRoot = '/invite';

  /// [inviteLink]'s path, for the router.
  static const inviteLinkPattern = '$inviteLinkRoot/:$inviteCodeParameter';

  /// The name of the code in [inviteLinkPattern].
  static const inviteCodeParameter = 'code';

  /// "What's your email?" (MvpInviteEmail), pushed over an invite link by
  /// the Make your account sheet's Continue with email. A place before
  /// sign-in.
  static String inviteLinkEmail(String code) =>
      '${inviteLink(code)}/$inviteEmailSegment';

  /// The part of [inviteLinkEmail] after the code.
  static const inviteEmailSegment = 'email';

  /// Check your email (MvpInviteCode), pushed over [inviteLinkEmail] by
  /// Send link, with `CodeSent.query` like [signInCode]. A place before
  /// sign-in.
  static String inviteLinkCode(String code) =>
      '${inviteLinkEmail(code)}/$codeSegment';

  /// Whether [location] is an invite link itself, not what is pushed over
  /// it.
  static bool isInviteLink(String location) {
    final parts = Uri.parse(location).pathSegments;
    return parts.length == 2 && '/${parts.first}' == inviteLinkRoot;
  }

  /// Whether [location] is one of the sign-in screens pushed over an invite
  /// link.
  static bool isInviteSignIn(String location) {
    final parts = Uri.parse(location).pathSegments;
    return parts.length > 2 &&
        '/${parts.first}' == inviteLinkRoot &&
        parts[2] == inviteEmailSegment;
  }

  /// Where someone who tapped Join on an invite waits while it is used
  /// (Sprint 13): the setup gate sends them here once they have a profile
  /// and no group. Outside the tabs; no board, so it looks like [setup].
  static const inviteJoining = '/joining';
}
