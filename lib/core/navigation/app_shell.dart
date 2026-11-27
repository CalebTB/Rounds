import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/widgets.dart';
import 'app_tabs.dart';
import 'tab_scroll.dart';

/// The tabs' frame: the current tab's screen, toasts above the tab bar,
/// and the tab bar built from [appTabs].
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: ToastHost(child: shell),
      bottomNavigationBar: AppTabBar(
        items: [
          for (final tab in appTabs)
            AppTabItem(
              label: tab.label(strings),
              icon: tab.icon,
              currentIcon: tab.currentIcon,
            ),
        ],
        currentIndex: shell.currentIndex,
        onSelected: (index) => _select(context, ref, index),
      ),
    );
  }

  /// Another tab switches to it. The current tab goes back to its root
  /// screen and its list goes back to the top (TabBar README).
  void _select(BuildContext context, WidgetRef ref, int index) {
    final again = index == shell.currentIndex;
    shell.goBranch(index, initialLocation: again);
    if (!again) return;
    scrollTabToTop(
      ref.read(tabScrollProvider(appTabs[index].path)),
      reduceMotion: ReduceMotion.isOn(context),
    );
  }
}
