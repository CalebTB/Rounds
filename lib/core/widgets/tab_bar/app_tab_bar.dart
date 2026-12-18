import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'app_tab_item.dart';
import 'tab_bar_tab.dart';

/// The tab bar (TabBar README): on `surface` with a 1px `fill` line on top,
/// at least `tab-bar` tall, with the home indicator inset under it in the
/// same colour. The tabs share the width equally.
///
/// The app shell supplies the [items], in order, and the current index.
/// [onSelected] is called for the current tab too, so the shell can scroll
/// that tab's list to the top. Wrap the tab bodies in `TabCrossfade` so
/// switching crossfades.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
  }) : assert(currentIndex >= 0 && currentIndex < items.length);

  final List<AppTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.fill)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: items[i].around(
                  TabBarTab(
                    item: items[i],
                    current: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
