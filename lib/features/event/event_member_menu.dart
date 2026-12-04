import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_copy_invite_link.dart';

/// A member's More menu on an event they don't host: the host's sheet
/// (MvpEventMenu) with the event's [title] and [subtitle], "Sat, Nov 28 ·
/// Hosted by Jordan", in its header, and a member's actions, Copy invite
/// link (Sprint 13; the group's link, `copyGroupInviteLink`), Add to
/// calendar and Add expense (Sprint 10), in the same stack of outlined
/// tiles (screen build notes, set 3: "a member's More menu … use[s] the
/// same stack"). No board draws it; Copy invite link sits above Add to
/// calendar, as on the host's.
///
/// Each action closes the sheet, then copies the link or calls
/// [onAddToCalendar] or [onAddExpense].
Future<void> showEventMemberMenu(
  BuildContext context, {
  required String title,
  required String subtitle,
  required VoidCallback onAddToCalendar,
  required VoidCallback onAddExpense,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) => AppSheetActions(
      actions: [
        AppSheetAction(
          label: strings.eventMenuCopyInviteLink,
          icon: AppIcons.link,
          onTap: () {
            Navigator.of(sheet).pop();
            unawaited(copyGroupInviteLink(context));
          },
        ),
        AppSheetAction(
          label: strings.eventMenuAddToCalendar,
          icon: AppIcons.calendar,
          onTap: () {
            Navigator.of(sheet).pop();
            onAddToCalendar();
          },
        ),
        AppSheetAction(
          label: strings.costsMenuAddExpense,
          icon: AppIcons.money,
          onTap: () {
            Navigator.of(sheet).pop();
            onAddExpense();
          },
        ),
      ],
    ),
  );
}
