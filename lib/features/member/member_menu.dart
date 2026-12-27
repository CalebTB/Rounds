import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'member_icons.dart';

/// A member's More menu (MvpMemberMenu): a sheet with their [name] for
/// its title and its choices as rows in one bordered list
/// (`AppSheetActions`), "Block Alex" over "Hide Alex's chat messages from
/// you.", then "Report Alex" over "Tell the Rounds team about a
/// problem.", the app's name from the app config.
///
/// Once they are [blocked], Block goes and Report stays: the Blocked
/// banner's Unblock is the way back (screen build notes, set 6), and no
/// board draws the menu then.
///
/// Each choice closes the sheet, then calls its own [onBlock] or
/// [onReport].
Future<void> showMemberMenu(
  BuildContext context, {
  required String name,
  required bool blocked,
  required VoidCallback onBlock,
  required VoidCallback onReport,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: name,
    builder: (sheet) {
      void then(VoidCallback action) {
        Navigator.of(sheet).pop();
        action();
      }

      return AppSheetActions(
        actions: [
          if (!blocked)
            AppSheetAction(
              label: strings.memberBlockAction(name),
              detail: strings.memberBlockActionDetail(name),
              icon: MemberIcons.block,
              onTap: () => then(onBlock),
            ),
          AppSheetAction(
            label: strings.memberReportAction(name),
            detail: strings.memberReportActionDetail(AppConfig.appName),
            icon: MemberIcons.report,
            onTap: () => then(onReport),
          ),
        ],
      );
    },
  );
}
