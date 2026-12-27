import 'package:material_ui/material_ui.dart';

import '../icons/app_icons.dart';
import 'app_menu_list.dart';
import 'app_menu_row.dart';

/// One choice in a sheet.
@immutable
class AppSheetAction {
  const AppSheetAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.detail,
    this.destructive = false,
  });

  final String label;
  final AppIcons icon;
  final VoidCallback onTap;

  /// An optional `footnote` line under the label.
  final String? detail;

  /// Label and icon in `danger`. Put it last.
  final bool destructive;
}

/// The choices in a sheet, as rows in one bordered group (`AppMenuList`;
/// Sheet README, Choices): each a plain icon and a `body` label, split by
/// a hairline. Never separate filled boxes.
class AppSheetActions extends StatelessWidget {
  const AppSheetActions({super.key, required this.actions});

  final List<AppSheetAction> actions;

  @override
  Widget build(BuildContext context) {
    return AppMenuList(
      children: [
        for (final action in actions)
          AppMenuRow(
            title: action.label,
            detail: action.detail,
            icon: action.icon,
            onTap: action.onTap,
            destructive: action.destructive,
            // A menu's labels keep their weight, with a second line too.
            strong: false,
          ),
      ],
    );
  }
}
