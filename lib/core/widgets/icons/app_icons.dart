/// Every icon the app draws, by name. Each is a file in `assets/icons/`,
/// copied path for path from the board named at the top of the file.
/// A screen names an icon here and never types a path.
enum AppIcons {
  tabHome('tab_home_outline'),
  tabHomeCurrent('tab_home_filled'),
  tabEvents('tab_events_outline'),
  tabEventsCurrent('tab_events_filled', hasGround: true),
  tabCrew('tab_crew_outline'),
  tabCrewCurrent('tab_crew_filled'),
  tabMoney('tab_money_outline'),
  tabMoneyCurrent('tab_money_filled', hasGround: true),

  /// A one-off's Settings tab (V2OneOffInside, V2OneOffSettings; Sprint
  /// 17).
  tabSettings('tab_settings_outline'),
  tabSettingsCurrent('tab_settings_filled'),
  back('back'),
  chevronForward('chevron_forward'),

  /// The group selector's chevron (V2SelectorHome).
  chevronDown('chevron_down'),
  bell('bell'),
  plus('plus'),
  minus('minus'),
  share('share'),
  more('more'),
  close('close'),
  check('check'),

  /// The check at the lighter stroke MvpNotify draws beside its other
  /// row icons (Allow notifications' "Answers and changes").
  checkLight('check_light'),
  alert('alert'),
  retry('retry'),
  offline('offline'),
  calendar('calendar'),
  place('place'),
  person('person'),
  edit('edit'),
  link('link'),
  plane('plane'),
  repeat('repeat'),
  gift('gift'),
  money('money'),

  /// The bars on the New event sheet's Poll the group (MvpNew; Sprint 7).
  poll('poll'),

  /// Block, a circle with a slash, on a member's More menu and the Blocked
  /// banner (MvpMemberMenu, MvpMemberBlocked; Sprint 8).
  block('block'),

  /// Report's flag, on a member's More menu (MvpMemberMenu; Sprint 8), and
  /// the chat hold menu's Report (V2ChatHold; chat piece 1).
  flag('flag'),

  /// The camera on the owner's group mark (MvpManage; Sprint 8).
  camera('camera'),

  /// Leave group's arrow out of a door (MvpManage, MvpManageMember;
  /// Sprint 8).
  leave('leave'),

  /// The sliders of the Crew tab's Group settings button (MvpCrew;
  /// Sprint 8).
  settings('settings'),

  /// Chat's notice and a message waiting to send (MvpChat, MvpChatOffline;
  /// Sprint 9).
  clock('clock'),

  /// The bell of a muted chat, and its Muted pill (MvpChatMuted; Sprint 9).
  bellOff('bell_off'),

  /// Chat's Send (MvpChat; Sprint 9).
  send('send'),

  /// Invite to group's Text it, a speech bubble (MvpCrewInvite; Sprint
  /// 13).
  message('message'),

  /// A one-off's mark, a ticket, in Who's it for and the group selector
  /// (V2CreateWhoSheet, V2SelectorOpen; Sprint 17).
  ticket('ticket'),

  /// Settings' Help and contact, a question in a circle (MvpSettings;
  /// Sprint 11).
  help('help'),

  /// Settings' Privacy policy and Terms, a page (MvpSettings' Terms and
  /// privacy, Sprint 11; split in two in Sprint 17.6).
  document('document'),

  /// Settings' Delete account, a bin (MvpSettings; Sprint 11), and the
  /// chat hold menu's Delete (V2ChatHoldOwn; chat piece 1).
  trash('trash'),

  /// The chat hold menu's Reply, a curved arrow back (V2ChatHold; chat
  /// piece 1).
  reply('reply'),

  /// The chat hold menu's Copy, two sheets (V2ChatHold; chat piece 1).
  copy('copy'),

  /// The chat's "3 new" and "Back to newest" pills, an arrow down
  /// (V2ChatNewBelow, Motion 41; chat piece 1).
  arrowDown('arrow_down'),

  /// The crew chat card's speech bubble, on its plum tile (V2CrewChatCard;
  /// Chat piece 2).
  chat('chat'),

  /// A raised hand: the headcount card's sunny tile and Ask who's free in
  /// the chat's Add menu (V2HeadcountCard, V2ChatAddMenu; Chat piece 2).
  hand('hand'),

  /// Three lines of different lengths: Poll in the chat's Add menu and the
  /// poll card's coral tile (V2ChatAddMenu, V2PollCard; Chat piece 2).
  chatPoll('chat_poll'),

  /// The quote mark on the banner over a form filled in from a chat
  /// message (V2ExpenseFromChat and the other "from a message" boards;
  /// Chat piece 4).
  quote('quote'),

  /// A bag: the chat hold menu's Add to bring list, and piece 6's chip
  /// (V2ChatHoldPlan, V2ChatSuggest; Chat piece 4).
  planBring('plan_bring'),

  /// A receipt: the chat hold menu's Split it, and piece 6's chip
  /// (V2ChatHoldPlan, V2ChatSuggest; Chat piece 4).
  planSplit('plan_split'),

  /// A calendar with a plus: the chat hold menu's Make an event, and piece
  /// 6's chip (V2ChatHoldPlan, V2ChatSuggest; Chat piece 4).
  planEvent('plan_event'),

  /// A calendar with its days dotted: the chat hold menu's Start a date
  /// poll, and piece 6's chip (V2ChatHoldPlan, V2ChatSuggest; Chat piece
  /// 4).
  planPoll('plan_poll'),

  /// A list with its dots: a birthday plan's Wishlist row (V2BdayPlan,
  /// V2BdayPlanAfter; Birthday piece 2).
  wishlist('wishlist'),

  /// A calendar with a plus: the event card's coral tile (V2ChatCardRsvp;
  /// Chat piece 5).
  calendarAdd('calendar_add'),

  /// A calendar with its days dotted: the date poll card's mint tile
  /// (V2ChatCardPoll; Chat piece 5).
  calendarDays('calendar_days'),

  /// A calendar struck through: a card whose plan is gone
  /// (V2ChatCardGone; Chat piece 5).
  calendarOff('calendar_off'),

  /// A sparkle: What's new's overline and its Settings row (V2WhatsNew,
  /// V2SettingsWhatsNew; What's new piece 1).
  sparkle('sparkle'),

  /// An at sign: Also new's "Mention a friend with @" (V2WhatsNewAlso;
  /// What's new piece 1, Part C).
  at('at'),

  /// A compass: the tour's offer overline and its Settings row
  /// (V2TourOffer, V2SettingsTour; Tour piece 1).
  compass('compass'),

  /// A birthday cake: Home's card on your birthday and on a friend's, the
  /// envelope, and the crew chat's line on the day (V2BdayHomeDay,
  /// V2BdayHomeToday, V2BdayEnvelope, V2BdayCrewChatDay; Birthday piece 1).
  cake('cake'),

  /// A stack of cards: a row of your profile's Birthday cards
  /// (V2BdayYouCards; Birthday piece 1).
  cards('cards'),

  /// A speech bubble on a button that opens the crew chat to say
  /// something: Say happy birthday on Home on a friend's birthday, and Say
  /// thanks at the end of the card (V2BdayHomeToday, V2BdayCardThanks;
  /// Birthday piece 1).
  chatSay('chat_say'),

  /// A picture: a page with no photos yet, and Choose from your phone
  /// (V2PhotosEmpty, V2PhotosAdd; Photos piece 1).
  photo('photo'),

  /// An arrow into a tray: Save on an open photo (V2PhotoOpen; Photos
  /// piece 1).
  photoSave('photo_save'),

  /// A padlock. Nothing draws it since hidden-1: what a group without
  /// Rounds+ can't use isn't shown (Caleb, Dec 27, 2026).
  lock('lock'),

  /// Four panes: Collage on an event's photos (V2CollageStart; Photos
  /// piece 2).
  collage('collage'),

  /// The magnifying glass: the Events tab's search button and the search
  /// field (V2SearchFromEvents, V2SearchEmpty; Search piece 1).
  search('search'),

  /// The glass at the lighter stroke V2SearchNothing draws in its circle.
  searchLight('search_light'),

  /// A speech bubble with square corners: Messages on search before
  /// typing (V2SearchEmpty; Search piece 1).
  searchMessages('search_messages'),

  /// A map pin: Places on search, and a found place's row (V2SearchEmpty,
  /// V2SearchResults; Search piece 1).
  searchPlace('search_place'),

  /// The heavy x in the search field's round Clear (V2SearchTyping; Search
  /// piece 1).
  clear('clear'),

  /// A drop of paint: the group's theme (V2PlusBuy, V2PlusPass; Rounds+
  /// piece 1).
  theme('theme'),

  /// A speech bubble with square corners: what Rounds+ does for chats
  /// (V2PlusBuy, V2PlusPass; Rounds+ piece 1).
  chatSquare('chat_square'),

  /// A plus in a ring: Room for more (V2PlusBuy, V2PlusPass; Rounds+ piece
  /// 1).
  moreRoom('more_room'),

  /// One four-pointed star: app icons and nudge voices (V2PlusBuy,
  /// V2PlusPass; Rounds+ piece 1).
  twinkle('twinkle'),

  /// An arrow out of a box: a row that leaves Rounds, as Manage with Apple
  /// does (V2PlusPass; Rounds+ piece 1).
  leavesApp('leaves_app'),

  /// A star: the photo that is the event's cover, in an open photo's menu
  /// and a past event's (V2PhotoMenuCover, V2EventMenuPast; Photos piece
  /// 2).
  star('star');

  const AppIcons(this._file, {this.hasGround = false});

  final String _file;

  /// True when part of the icon is the ground showing through (the line on
  /// the filled calendar, the sign on the filled coin). That part is drawn
  /// in the colour behind the icon.
  final bool hasGround;

  String get assetPath => 'assets/icons/$_file.svg';
}
