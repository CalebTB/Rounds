import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/app_icon/app_icon_return.dart';
import '../../features/chat/chat_outbox_sending.dart';
import '../../features/crew/live_membership.dart';
import '../../features/one_offs/claim/web_answers_toast.dart';
import '../../l10n/generated/app_localizations.dart';
import '../launch/launch_providers.dart';
import '../setup/first_arrival.dart';
import '../setup/setup_gate.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';
import 'app_tabs.dart';
import 'group_switch_reset.dart';
import 'quiet_tab_reset.dart';
import 'tab_bar_arrival.dart';
import 'tab_scroll.dart';
import 'tab_switch.dart';

/// The tabs' frame: the current tab's screen, toasts above the tab bar,
/// and the tab bar built from [appTabs]. While it shows, a removal on
/// another phone is heard live (`LiveMembership`), and chat messages
/// typed offline go out when the phone is back (`ChatOutboxSending`).
/// Answers from the web that came over at sign-in are said in a toast
/// (`WebAnswersToast`, Sprint 18). Each time the app is opened on it, the
/// phone's icon goes back to Standard if Rounds+ has ended
/// (`AppIconReturn`, plus-2).
/// A screen inside the tabs that sends you to another tab, as Home's See
/// all does, switches through the tab bar's own path (`TabSwitch`).
///
/// On the first Home after starting or joining a group the tab bar slides
/// up (Motion 23). The shell reads that before Home is built, because Home
/// clears the signal when it plays its own part.
///
/// The same frame holds a one-off's tabs (Sprint 17, [oneOff]): [tabs] is
/// [oneOffTabs] then, and picking another one-off sends each tab back to
/// its root, as picking another group does.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.shell,
    required this.tabs,
    this.oneOff = false,
  });

  final StatefulNavigationShell shell;

  /// The tabs, in order: [appTabs], or a one-off's.
  final List<AppTab> tabs;

  /// Whether these are a one-off's tabs.
  final bool oneOff;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final bool _arriving;

  /// Motion 25's cue, on a cold start: the tab bar slides up as the
  /// launch cover's overlap opens.
  late final ValueListenable<bool>? _startUp;

  @override
  void initState() {
    super.initState();
    // Read now, before Home's initState takes the signal.
    _arriving = ref.read(firstArrivalProvider).pending;
    _startUp = ref.read(startUpArrivalProvider).cue;
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A tab coming back drops its pages in this frame.
    QuietTabReset.endAfterFrame();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final shell = widget.shell;
    return Scaffold(
      body: LiveMembership(
        child: ChatOutboxSending(
          child: ToastHost(
            child: WebAnswersToast(
              child: TabSwitch(
                select: _select,
                paths: [for (final tab in widget.tabs) tab.path],
                child: GroupSwitchReset(
                  currentRoot: () =>
                      widget.tabs[widget.shell.currentIndex].path,
                  tabRoots: [for (final tab in widget.tabs) tab.path],
                  homeRoot: widget.tabs.first.path,
                  selected: widget.oneOff
                      ? currentOneOffIdProvider
                      : currentGroupIdProvider,
                  child: AppIconReturn(child: shell),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: TabBarArrival(
        arriving: _arriving || _startUp != null,
        cue: _startUp,
        child: AppTabBar(
          items: [
            for (final tab in widget.tabs)
              AppTabItem(
                label: tab.label(strings),
                icon: tab.icon,
                currentIcon: tab.currentIcon,
                around: tab.around,
              ),
          ],
          currentIndex: shell.currentIndex,
          onSelected: (index) => _select(index),
        ),
      ),
    );
  }

  /// The tabs left with Your profile open, or a page over it: each comes
  /// back on its root screen, crossfading in with no slide (Caleb, Sprint
  /// 11; `QuietTabReset`). Other pages wait in their tab, as iOS keeps
  /// them.
  final _rootOnReturn = <int>{};

  /// Another tab switches to it. The current tab goes back to its root
  /// screen and its list goes back to the top (TabBar README): the router's
  /// screens above the root, and a page an event card opened over it
  /// (Motion 14's `CardOpenRoute`), which sits on the tab's navigator
  /// outside the router.
  ///
  /// With [toRoot] another tab lands on its root screen the same way, as
  /// See all lands on Events' list (`TabSwitch`); its list keeps its place.
  /// A tab left on Your profile lands on its root screen too.
  void _select(int index, {bool toRoot = false}) {
    final shell = widget.shell;
    final again = index == shell.currentIndex;
    if (!again && _onYourProfile(shell.currentIndex)) {
      _rootOnReturn.add(shell.currentIndex);
    }
    final quiet = _rootOnReturn.remove(index);
    final reset = quiet || again || toRoot;
    if (quiet) {
      QuietTabReset.start(
        shell.route.branches[index].navigatorKey.currentState,
      );
    }
    if (reset) {
      shell.route.branches[index].navigatorKey.currentState?.popUntil(
        (route) => route.settings is Page,
      );
    }
    shell.goBranch(index, initialLocation: reset);
    if (!again) return;
    scrollTabToTop(
      ref.read(tabScrollProvider(widget.tabs[index].path)),
      reduceMotion: ReduceMotion.isOn(context),
    );
  }

  /// Whether the tab at [index], the current one, shows Your profile or a
  /// page over it (`AppRoutes.youOn`).
  bool _onYourProfile(int index) {
    final location = GoRouter.of(context).state.matchedLocation;
    final you = AppRoutes.youOn(widget.tabs[index].path);
    return location == you || location.startsWith('$you/');
  }
}
