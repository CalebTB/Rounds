import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/birthday/chip_in/chip_in_route.dart';
import '../../features/birthday/plan/birthday_plan_screen.dart';
import '../../features/birthday/sign/birthday_sign_route.dart';
import '../../features/birthday/wishlist/wishlist_route.dart';
import '../../features/app_icon/app_icon_screen.dart';
import '../../features/calendar_feed/calendar_feed_screen.dart';
import '../../features/chat/chat_room.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/circles/circle_screen.dart';
import '../../features/crew/crew_screen.dart';
import '../../features/crew/invite_screen.dart';
import '../../features/event/event_screen.dart';
import '../../features/event/over_crew_chat.dart';
import '../../features/event/over_event_chat.dart';
import '../../features/event/guests_screen.dart';
import '../../features/events/events_screen.dart';
import '../../features/group_theme/group_theme_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/inbox/inbox_screen.dart';
import '../../features/manage/manage_screen.dart';
import '../../features/expense/expense_screen.dart';
import '../../features/member/member_screen.dart';
import '../../features/money_tab/money_screen.dart';
import '../../features/photos/album/photo_album_screen.dart';
import '../../features/photos/event/event_photos_screen.dart';
import '../../features/nudge_voice/nudge_voice_screen.dart';
import '../../features/plus/pass_page/pass_screen.dart';
import '../../features/poll_answers/answers_screen.dart';
import '../../features/bring/screen/bring_screen.dart';
import '../../features/santa/screen/santa_screen.dart';
import '../../features/santa/screen/santa_wish_screen.dart';
import '../../features/search/over_search.dart';
import '../../features/settle/owed_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settle/settle_screen.dart';
import '../../features/tour/tour_anchor.dart';
import '../../features/waiting/who_hasnt_screen.dart';
import '../../features/you/you_screen.dart';
import '../../features/your_groups/your_groups_screen.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';
import 'expense_back.dart';
import 'push_page.dart';

/// One tab: where it lives, what the tab bar shows, its root screen, the
/// screens pushed inside it, which keep the tab bar, and the screens opened
/// from it that cover the tab bar.
@immutable
class AppTab {
  const AppTab({
    required this.path,
    required this.label,
    required this.icon,
    required this.currentIcon,
    required this.root,
    this.routes = const [],
    this.coveringRoutes = _noRoutes,
    this.around = _asItIs,
  });

  final String path;
  final String Function(AppLocalizations strings) label;
  final AppIcons icon;
  final AppIcons currentIcon;
  final WidgetBuilder root;

  /// The screens pushed inside this tab, by paths under [path].
  final List<RouteBase> routes;

  /// The screens opened from this tab, by paths under [path], that sit
  /// over the tabs on the router's [root] navigator and so cover the tab
  /// bar, such as Event chat. Made for each router, since the root
  /// navigator is its own.
  final List<RouteBase> Function(GlobalKey<NavigatorState> root) coveringRoutes;

  /// Wraps the tab bar's item for this tab: the tour's anchor on the tabs
  /// it stops at (tour-1, "The pick"); as it is on the others.
  final Widget Function(Widget item) around;
}

/// A tab bar item as it is.
Widget _asItIs(Widget item) => item;

/// No covering routes: the tabs that open none.
List<RouteBase> _noRoutes(GlobalKey<NavigatorState> root) => const [];

/// The tabs, in order. The one list: the tab bar and the router both read
/// it, so Money is one more entry in its own sprint. The first tab is
/// where signing in lands.
final appTabs = <AppTab>[
  AppTab(
    path: AppRoutes.home,
    label: (s) => s.tabHome,
    icon: AppIcons.tabHome,
    currentIcon: AppIcons.tabHomeCurrent,
    root: (_) => const HomeScreen(),
    routes: [
      _eventPage(),
      _eventPhotosPage(),
      _santaPage(),
      _bringPage(),
      _guestsPage(),
      _waitingPage(),
      _answersPage(),
      // Notifications, pushed by the bell, keeping the tab bar
      // (`AppRoutes.notifications`).
      GoRoute(
        path: AppRoutes.notificationsSegment,
        pageBuilder: (context, state) => pushPage(state, const InboxScreen()),
      ),
      ..._moneyPages(),
      _youPage(),
      _albumPage(),
      _invitePage(),
      _birthdayPlanPage(),
    ],
    coveringRoutes: _chatPage,
  ),
  AppTab(
    path: AppRoutes.events,
    label: (s) => s.tabEvents,
    icon: AppIcons.tabEvents,
    currentIcon: AppIcons.tabEventsCurrent,
    around: (item) => TourAnchor(id: TourAnchorId.tabEvents, child: item),
    root: (_) => const EventsScreen(),
    routes: [
      _eventPage(),
      _eventPhotosPage(),
      _santaPage(),
      _bringPage(),
      _guestsPage(),
      _waitingPage(),
      _answersPage(),
      _expensePage(),
      // A cost's Nudge opens Owed to you in the tab it is in.
      _owedPage(),
      _youPage(),
      _albumPage(),
    ],
    coveringRoutes: _chatPage,
  ),
  AppTab(
    path: AppRoutes.crew,
    label: (s) => s.tabCrew,
    icon: AppIcons.tabCrew,
    currentIcon: AppIcons.tabCrewCurrent,
    around: (item) => TourAnchor(id: TourAnchorId.tabCrew, child: item),
    root: (_) => const CrewScreen(),
    routes: [
      _invitePage(),
      GoRoute(
        path: AppRoutes.manageSegment,
        pageBuilder: (context, state) => pushPage(state, const ManageScreen()),
        routes: _overGroupSettings(),
      ),
      GoRoute(
        path: AppRoutes.memberPattern,
        pageBuilder: (context, state) => pushPage(
          state,
          MemberScreen(
            personId: state.pathParameters[AppRoutes.personIdParameter]!,
          ),
        ),
        // Their birthday plan, from Open the birthday plan on their
        // profile (bday-1), its back naming them.
        routes: [_birthdayPlanPage(back: BirthdayPlanBack.person)],
      ),
      // A friend's birthday plan, from their Birthdays tile (bday-1).
      _birthdayPlanPage(),
      // A circle, from its tile, and its events' pages, from its Coming up
      // (Sprint 16.5).
      GoRoute(
        path: AppRoutes.circlePattern,
        pageBuilder: (context, state) => pushPage(
          state,
          CircleScreen(
            circleId: state.pathParameters[AppRoutes.circleIdParameter]!,
          ),
        ),
      ),
      _eventPage(),
      _eventPhotosPage(),
      _santaPage(),
      _bringPage(),
      _guestsPage(),
      _waitingPage(),
      _answersPage(),
      _expensePage(),
      _settlePage(),
      _owedPage(),
      _youPage(),
      _albumPage(),
    ],
    coveringRoutes: _chatPage,
  ),
  AppTab(
    path: AppRoutes.money,
    label: (s) => s.tabMoney,
    icon: AppIcons.tabMoney,
    currentIcon: AppIcons.tabMoneyCurrent,
    around: (item) => TourAnchor(id: TourAnchorId.tabMoney, child: item),
    root: (_) => const MoneyScreen(),
    routes: [..._moneyPages(), _youPage(), _albumPage()],
  ),
];

/// The pages an event page opens inside its tab, for a one-off's Event
/// tab (Sprint 17, `oneOffTabs`): its Secret Santa, the host's Who hasn't
/// (nudges-1), bring list, poll
/// answers, a cost's pages, Your profile and, from the bell,
/// Notifications. Its chat covers the tab bar
/// ([eventCoveringPages]).
List<RouteBase> eventTabPages() => [
  _santaPage(),
  _waitingPage(),
  _bringPage(),
  _answersPage(),
  ..._moneyPages(),
  _youPage(),
  _albumPage(),
  GoRoute(
    path: AppRoutes.notificationsSegment,
    pageBuilder: (context, state) => pushPage(state, const InboxScreen()),
  ),
];

/// An event page's chat, over the tabs, for a one-off's Event tab.
List<RouteBase> eventCoveringPages(GlobalKey<NavigatorState> root) =>
    _chatPage(root);

/// Your profile and what opens over it, for a one-off's tabs.
List<RouteBase> youPages() => [_youPage(), _albumPage()];

/// A cost's Expense screen, Settle up and Owed to you, for a one-off's
/// Money tab.
List<RouteBase> moneyPages() => _moneyPages();

/// Money's pages, pushed inside the tab they were opened from, keeping the
/// tab bar: a cost's Expense screen, Settle up and Owed to you (Sprint 10).
/// Home's Balances and the Money tab open all three; Events opens the
/// Expense screen from the event page's Costs card, and Owed to you from a
/// cost's Nudge; Crew opens Settle up and Owed to you from a member's
/// profile.
List<RouteBase> _moneyPages() => [_expensePage(), _settlePage(), _owedPage()];

/// Your profile, with Your groups, Settings and Calendar feed pushed over
/// it, inside the tab it was opened from (`AppRoutes.youOn`, Sprint 11).
/// Every tab's top bar has your initial, so every tab has these. Group
/// settings opens over
/// Your profile or Settings in the same tab, so its back returns there.
/// Invite to group, in the Crew tab and, from Home's Invite buttons, in
/// Home (`AppRoutes.inviteOn`).
GoRoute _invitePage() => GoRoute(
  path: AppRoutes.inviteSegment,
  pageBuilder: (context, state) => pushPage(state, const InviteScreen()),
);

GoRoute _youPage() => GoRoute(
  path: AppRoutes.youSegment,
  pageBuilder: (context, state) => pushPage(state, const YouScreen()),
  routes: [
    _groupSettingsPage(back: (s) => s.settingsBack),
    GoRoute(
      path: AppRoutes.youGroupsSegment,
      pageBuilder: (context, state) =>
          pushPage(state, const YourGroupsScreen()),
      routes: [
        GoRoute(
          path: AppRoutes.youGroupManagePattern,
          pageBuilder: (context, state) => pushPage(
            state,
            ManageScreen(
              back: (s) => s.yourGroupsTitle,
              groupId: state.pathParameters['groupId'],
            ),
          ),
          routes: _overGroupSettings(),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.settingsSegment,
      pageBuilder: (context, state) => pushPage(state, const SettingsScreen()),
      routes: [
        GoRoute(
          path: AppRoutes.calendarFeedSegment,
          pageBuilder: (context, state) =>
              pushPage(state, const CalendarFeedScreen()),
        ),
        GoRoute(
          path: AppRoutes.appIconSegment,
          pageBuilder: (context, state) =>
              pushPage(state, const AppIconScreen()),
        ),
        _groupSettingsPage(back: (s) => s.calendarFeedBack),
      ],
    ),
  ],
);

/// A friend's birthday plan (`AppRoutes.birthdayPlan`, bday-1), pushed
/// inside Home or Crew, keeping the tab bar (Motion 10), its back naming
/// the tab, or the friend when [back] says their profile opened it.
GoRoute _birthdayPlanPage({BirthdayPlanBack back = BirthdayPlanBack.tab}) =>
    GoRoute(
      path: AppRoutes.birthdayPlanPattern,
      pageBuilder: (context, state) => pushPage(
        state,
        BirthdayPlanScreen(
          planId: state.pathParameters[AppRoutes.planIdParameter]!,
          back: back,
        ),
      ),
      // Sign the group card (bday-1 Part C), a friend's wishlist (bday-2)
      // and the gift chip-in (bday-3), each pushed over the plan.
      routes: [birthdaySignRoute(), birthdayWishlistRoute(), chipInRoute()],
    );

/// Group settings pushed over the page under it, its back reading [back].
GoRoute _groupSettingsPage({
  required String Function(AppLocalizations strings) back,
}) => GoRoute(
  path: AppRoutes.manageSegment,
  pageBuilder: (context, state) => pushPage(state, ManageScreen(back: back)),
  routes: _overGroupSettings(),
);

/// What Rounds+ opens over a Group settings page, whichever way in, for the
/// same group: its theme (themes-1), its pass (plus-1) and its nudge voice
/// (plus-2).
List<RouteBase> _overGroupSettings() => [
  GoRoute(
    path: AppRoutes.groupThemeSegment,
    pageBuilder: (context, state) => pushPage(
      state,
      GroupThemeScreen(
        groupId: state.pathParameters[AppRoutes.groupIdParameter],
      ),
    ),
  ),
  GoRoute(
    path: AppRoutes.passSegment,
    pageBuilder: (context, state) => pushPage(
      state,
      PassScreen(groupId: state.pathParameters[AppRoutes.groupIdParameter]),
    ),
  ),
  GoRoute(
    path: AppRoutes.nudgeVoiceSegment,
    pageBuilder: (context, state) => pushPage(
      state,
      NudgeVoiceScreen(
        groupId: state.pathParameters[AppRoutes.groupIdParameter],
      ),
    ),
  ),
];

/// A cost's Expense screen (`AppRoutes.expenseOn`).
GoRoute _expensePage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.expensePattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(over, state, _expenseScreen(state)),
);

ExpenseScreen _expenseScreen(GoRouterState state) => ExpenseScreen(
  expenseId: state.pathParameters[AppRoutes.expenseIdParameter]!,
  back: ExpenseBack.fromWire(
    state.uri.queryParameters[AppRoutes.expenseBackQuery],
  ),
);

/// Settle up with a person (`AppRoutes.settleOn`).
GoRoute _settlePage() => GoRoute(
  path: AppRoutes.settlePattern,
  pageBuilder: (context, state) => pushPage(
    state,
    SettleScreen(personId: state.pathParameters[AppRoutes.personIdParameter]!),
  ),
);

/// Owed to you by a person (`AppRoutes.owedOn`).
GoRoute _owedPage() => GoRoute(
  path: AppRoutes.owedPattern,
  pageBuilder: (context, state) => pushPage(
    state,
    OwedScreen(personId: state.pathParameters[AppRoutes.personIdParameter]!),
  ),
);

/// The event page, pushed inside Home or Events, keeping the tab bar
/// ("event detail … keep[s] it"), its back reading that tab
/// (`AppRoutes.eventOn`). One for each tab, since a route sits in one
/// place, and one [over] a crew chat ([_overCrewChat]).
GoRoute _eventPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.eventPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    EventScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
);

/// An event opened on its Photos page (`AppRoutes.eventPhotosOn`,
/// photos-1), wherever [_eventPage] opens one on its Details.
GoRoute _eventPhotosPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.eventPhotosPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    EventPhotosScreen(
      eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
    ),
  ),
);

/// A group's album (`AppRoutes.albumOn`, photos-1), pushed inside every tab
/// Group settings opens in, keeping the tab bar.
GoRoute _albumPage() => GoRoute(
  path: AppRoutes.albumPattern,
  pageBuilder: (context, state) => pushPage(
    state,
    PhotoAlbumScreen(
      groupId: state.pathParameters[AppRoutes.groupIdParameter]!,
    ),
  ),
);

/// An event's guest list, pushed inside Home or Events beside the event
/// page it opens from, keeping the tab bar (`AppRoutes.guestsOn`). A
/// sibling of the event page, as the Secret Santa is, so an event page a
/// card opened (Motion 14) stays under it.
GoRoute _guestsPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.guestsPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    GuestsScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
);

/// An event's Who hasn't, for its host (nudges-1), pushed inside the tab
/// beside the event page it opens from, keeping the tab bar
/// (`AppRoutes.waitingOn`): a sibling of the event page, as the guest list
/// is. [over] a crew chat, it sits on the root navigator under the chat's
/// path, as the rest of [_overCrewChat] do.
GoRoute _waitingPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.waitingPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    WhoHasntScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
);

/// Who hasn't over an event's chat (`AppRoutes.waitingOverChat`), from
/// the host's row on a card in it (Chat piece 6), on the router's [root]
/// navigator under the chat's path, so it covers the tab bar as the chat
/// does and Back returns to the chat. It brings its own page behind it, as
/// a page over a crew chat does, so its words are drawn in the app's style;
/// the card's event has a name of its own in the path, apart from the
/// chat's (`AppRoutes.cardEventIdParameter`).
GoRoute _waitingOverEventChat(GlobalKey<NavigatorState> root) => GoRoute(
  path: AppRoutes.waitingOverEventChatPattern,
  parentNavigatorKey: root,
  pageBuilder: (context, state) => pushPage(
    state,
    Scaffold(
      body: WhoHasntScreen(
        eventId: state.pathParameters[AppRoutes.cardEventIdParameter]!,
      ),
    ),
  ),
);

/// A date poll's Everyone's answers, pushed inside Home or Events beside
/// the event page it opens from, keeping the tab bar
/// (`AppRoutes.answersOn`): a sibling of the event page, as the guest list
/// is, so an event page a card opened (Motion 14) stays under it.
GoRoute _answersPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.answersPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    AnswersScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
);

/// An event's chat, opened from Home or Events beside the event page it
/// opens from (`AppRoutes.chatOn`), on the router's [root] navigator, so it
/// covers the tab bar as the event form does. The event page, and one a
/// card opened (Motion 14), stays under it in its tab.
///
/// A group's crew chat (`AppRoutes.crewChatOn`, Chat piece 2) opens the
/// same way, from the Crew tab's card or from a crew push or bell row
/// over Home.
List<RouteBase> _chatPage(GlobalKey<NavigatorState> root) => [
  _eventChatPage(root),
  GoRoute(
    path: AppRoutes.crewChatPattern,
    parentNavigatorKey: root,
    pageBuilder: (context, state) => pushPage(
      state,
      ChatScreen(
        room: ChatRoom.group(state.pathParameters[AppRoutes.groupIdParameter]!),
      ),
    ),
    routes: _overCrewChat(root),
  ),
];

/// An event's chat (`AppRoutes.chatOn`), on the router's [root] navigator.
/// Opened by a search result it opens on the message found
/// (`AppRoutes.foundInChat`).
GoRoute _eventChatPage(GlobalKey<NavigatorState> root) => GoRoute(
  path: AppRoutes.chatPattern,
  parentNavigatorKey: root,
  pageBuilder: (context, state) => pushPage(
    state,
    ChatScreen(
      room: ChatRoom.event(state.pathParameters[AppRoutes.eventIdParameter]!),
      foundId: state.uri.queryParameters[AppRoutes.foundMessageQuery],
    ),
  ),
  routes: [
    _waitingOverEventChat(root),
    _bringOverEventChat(root),
    _expenseOverEventChat(root),
  ],
);

/// The event's own bring list over its chat (`AppRoutes.bringOverChat`),
/// from a grey line in it (Motion 52). The chat's path already names the
/// event.
GoRoute _bringOverEventChat(GlobalKey<NavigatorState> root) => GoRoute(
  path: AppRoutes.bringSegment,
  parentNavigatorKey: root,
  pageBuilder: (context, state) => _pushOverEventChat(
    state,
    BringScreen(
      eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
      openedFor: state.uri.queryParameters[AppRoutes.bringSlotQuery],
    ),
  ),
);

/// A cost over its event's chat (`AppRoutes.expenseOverChat`), from the
/// grey line that names it (Motion 52).
GoRoute _expenseOverEventChat(GlobalKey<NavigatorState> root) => GoRoute(
  path: AppRoutes.expensePattern,
  parentNavigatorKey: root,
  pageBuilder: (context, state) =>
      _pushOverEventChat(state, _expenseScreen(state)),
);

/// [child] pushed (Motion 10) over the event's chat its path is under, on
/// the root navigator (`overEventChat`).
Page<void> _pushOverEventChat(GoRouterState state, Widget child) => pushPage(
  state,
  overEventChat(
    chat: AppRoutes.eventChatOf(state.matchedLocation),
    child: child,
  ),
);

/// The event page a crew chat's event card opens, and what that page
/// opens, over the crew chat on the router's [root] navigator, with no tab
/// bar, as the chat has none (`EventTab.overCrewChat`, Caleb, Dec 15): its
/// guest list, poll answers, bring list, Secret Santa, a cost and its
/// chat, under the crew chat's path, so Back from each comes back down to
/// the crew chat as it was left. The card opens the event page itself by
/// growing into it (Motion 14); this one is for the router.
List<RouteBase> _overCrewChat(GlobalKey<NavigatorState> root) => [
  _eventPage(root),
  _eventPhotosPage(root),
  _guestsPage(root),
  _answersPage(root),
  _bringPage(root),
  _santaPage(root),
  _expensePage(root),
  _eventChatPage(root),
  _waitingPage(root),
];

/// The event page a search result opens, and what that page opens, over
/// the search on the router's [root] navigator (`EventTab.overSearch`,
/// search-1): the same pages a crew chat's event card opens
/// ([_overCrewChat]), under the search's path, so Back from each comes
/// back down to the results as they were left. A message found in an
/// event's chat opens that chat here too.
List<RouteBase> eventPagesOverSearch(GlobalKey<NavigatorState> root) =>
    _overCrewChat(root);

/// The crew chat a search result opens on the message found
/// (`AppRoutes.foundInChat`), over the search on the router's [root]
/// navigator, and over it what its event cards open.
GoRoute crewChatOverSearch(GlobalKey<NavigatorState> root) => GoRoute(
  path: AppRoutes.foundCrewChatPattern,
  parentNavigatorKey: root,
  pageBuilder: (context, state) => pushPage(
    state,
    ChatScreen(
      room: ChatRoom.group(
        state.pathParameters[AppRoutes.foundGroupIdParameter]!,
      ),
      foundId: state.uri.queryParameters[AppRoutes.foundMessageQuery],
    ),
  ),
  routes: _overCrewChat(root),
);

/// [child] pushed (Motion 10) in its tab, or [over] a crew chat or a
/// search on the root navigator, where it brings its own page behind it
/// and names the crew chat or the search as where it sits (`overCrewChat`,
/// `overSearch`).
Page<void> _pushOn(
  GlobalKey<NavigatorState>? over,
  GoRouterState state,
  Widget child,
) => pushPage(state, switch (over) {
  null => child,
  _
      when AppRoutes.isOverSearch(state.matchedLocation) &&
          !AppRoutes.isOverCrewChat(state.matchedLocation) =>
    overSearch(search: AppRoutes.searchOf(state.matchedLocation), child: child),
  _ => overCrewChat(
    tabRoot: AppRoutes.crewChatTabOf(state.matchedLocation),
    groupId: state.pathParameters[AppRoutes.groupIdParameter]!,
    child: child,
  ),
});

/// An event's bring list, pushed inside Home or Events beside the event
/// page it opens from, keeping the tab bar (`AppRoutes.bringOn`): a
/// sibling of the event page, as the Secret Santa is.
GoRoute _bringPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.bringPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    BringScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
);

/// An event's Secret Santa, pushed inside Home or Events beside the event
/// page it opens from, keeping the tab bar (`AppRoutes.santaOn`), with
/// your wish list after the draw pushed over it. A sibling of the event
/// page rather than under it, so an event page a card opened (Motion 14)
/// stays under it instead of a second one.
GoRoute _santaPage([GlobalKey<NavigatorState>? over]) => GoRoute(
  path: AppRoutes.santaPattern,
  parentNavigatorKey: over,
  pageBuilder: (context, state) => _pushOn(
    over,
    state,
    SantaScreen(eventId: state.pathParameters[AppRoutes.eventIdParameter]!),
  ),
  routes: [
    GoRoute(
      path: AppRoutes.santaWishSegment,
      parentNavigatorKey: over,
      pageBuilder: (context, state) => _pushOn(
        over,
        state,
        SantaWishScreen(
          eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
        ),
      ),
    ),
  ],
);
