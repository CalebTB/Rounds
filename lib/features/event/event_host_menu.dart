import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The host's More menu (MvpEventMenu): a sheet with the event's [title]
/// and [subtitle], "Sat, Nov 28 · You're hosting" (`EventWhenWords`), in
/// its header, and its choices, rows in one bordered list
/// (`AppSheetActions`): Edit event, Event cover (photos-2,
/// V2EventMenuUpcoming; [onCover] is null for a one-off, which has none),
/// Copy invite link (Sprint
/// 13; [onCopyInviteLink] copies the group's link, or a one-off's own guest
/// link from Sprint 17), Add to calendar, Add
/// expense (Sprint 10; no board draws it here), then Cancel event last, in
/// `danger`.
///
/// A cancelled event has no menu at all: it can't be edited or cancelled
/// again (MvpEventCancelled draws no More).
///
/// Each action closes the sheet, then calls [onEdit], [onCover], [onCopyInviteLink],
/// [onAddToCalendar], [onAddExpense] or [onCancel].
Future<void> showEventHostMenu(
  BuildContext context, {
  required String title,
  required String subtitle,
  required VoidCallback onEdit,
  VoidCallback? onCover,
  required VoidCallback onCopyInviteLink,
  required VoidCallback onAddToCalendar,
  required VoidCallback onAddExpense,
  required VoidCallback onCancel,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) => AppSheetActions(
      actions: [
        AppSheetAction(
          label: strings.eventMenuEdit,
          icon: AppIcons.edit,
          onTap: () {
            Navigator.of(sheet).pop();
            onEdit();
          },
        ),
        if (onCover != null)
          AppSheetAction(
            label: strings.eventCoverTitle,
            detail: strings.eventCoverMenuNote,
            icon: AppIcons.photo,
            onTap: () {
              Navigator.of(sheet).pop();
              onCover();
            },
          ),
        AppSheetAction(
          label: strings.eventMenuCopyInviteLink,
          icon: AppIcons.link,
          onTap: () {
            Navigator.of(sheet).pop();
            onCopyInviteLink();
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
        AppSheetAction(
          label: strings.eventCancel,
          icon: AppIcons.close,
          destructive: true,
          onTap: () {
            Navigator.of(sheet).pop();
            onCancel();
          },
        ),
      ],
    ),
  );
}

/// The host's More menu once a group's event is over (V2EventMenuPast):
/// the event's [title] and "Sat, Oct 17 · You hosted" ([subtitle]), then
/// Event cover, Make a collage where the event has photos ([onCollage]),
/// and Do it again. Each closes the sheet, then calls its own.
Future<void> showPastEventHostMenu(
  BuildContext context, {
  required String title,
  required String subtitle,
  required VoidCallback onCover,
  required VoidCallback? onCollage,
  required VoidCallback onAgain,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) {
      void choose(VoidCallback act) {
        Navigator.of(sheet).pop();
        act();
      }

      return AppSheetActions(
        actions: [
          AppSheetAction(
            label: strings.eventCoverTitle,
            detail: strings.eventCoverPastMenuNote,
            icon: AppIcons.photo,
            onTap: () => choose(onCover),
          ),
          if (onCollage != null)
            AppSheetAction(
              label: strings.eventCoverMakeCollage,
              icon: AppIcons.collage,
              onTap: () => choose(onCollage),
            ),
          AppSheetAction(
            label: strings.pastEventDoItAgain,
            icon: AppIcons.repeat,
            onTap: () => choose(onAgain),
          ),
        ],
      );
    },
  );
}
