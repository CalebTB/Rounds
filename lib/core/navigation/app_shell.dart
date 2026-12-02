import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/chat/chat_outbox_sending.dart';
import '../../features/crew/live_membership.dart';
import '../../l10n/generated/app_localizations.dart';
import '../setup/first_arrival.dart';
import '../widgets/widgets.dart';
import 'app_tabs.dart';
import 'tab_bar_arrival.dart';
import 'tab_scroll.dart';
import 'tab_switch.dart';

/// The tabs' frame: the current tab's screen, toasts above the tab bar,
/// and the tab bar built from [appTabs]. While it shows, a removal on
/// another phone is heard live (`LiveMembership`), and chat messages
/// typed offline go out when the phone is back (`ChatOutboxSending`).
/// A screen inside the tabs that sends you to another tab, as Home's See
/// all does, switches through the tab bar's own path (`TabSwitch`).
///
/// On the first Home after starting or joining a group the tab bar slides
/// up (Motion 23). The shell reads that before Home is built, because Home
/// clears the signal when it plays its own part.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final bool _arriving;

  @override
  void initState() {
    super.initState();
    // Read now, before Home's initState takes the signal.
    _arriving = ref.read(firstArrivalProvider).pending;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final shell = widget.shell;
    return Scaffold(
      body: LiveMembership(
        child: ChatOutboxSending(
          child: ToastHost(
            child: TabSwitch(select: _select, child: shell),
          ),
        ),
      ),
      bottomNavigationBar: TabBarArrival(
        arriving: _arriving,
        child: AppTabBar(
          items: [
            for (final tab in appTabs)
              AppTabItem(
                label: tab.label(strings),
                icon: tab.icon,
                currentIcon: tab.currentIcon,
              ),
          ],
          currentIndex: shell.currentIndex,
          onSelected: (index) => _select(index),
        ),
      ),
    );
  }

  /// Another tab switches to it. The current tab goes back to its root
  /// screen and its list goes back to the top (TabBar README): the router's
  /// screens above the root, and a page an event card opened over it
  /// (Motion 14's `CardOpenRoute`), which sits on the tab's navigator
  /// outside the router.
  ///
  /// With [toRoot] another tab lands on its root screen the same way, as
  /// See all lands on Events' list (`TabSwitch`); its list keeps its place.
  void _select(int index, {bool toRoot = false}) {
    final shell = widget.shell;
    final again = index == shell.currentIndex;
    final reset = again || toRoot;
    if (reset) {
      shell.route.branches[index].navigatorKey.currentState?.popUntil(
        (route) => route.settings is Page,
      );
    }
    shell.goBranch(index, initialLocation: reset);
    if (!again) return;
    scrollTabToTop(
      ref.read(tabScrollProvider(appTabs[index].path)),
      reduceMotion: ReduceMotion.isOn(context),
    );
  }
}
