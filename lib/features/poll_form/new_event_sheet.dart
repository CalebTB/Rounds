import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'new_event_way_tile.dart';

/// The two ways to start something from the New event sheet.
enum NewEventWay {
  /// Create event: you pick the day.
  setADate,

  /// Start a poll: friends vote on a few days, then you pick.
  pollTheGroup,
}

/// Opens the New event sheet over the screen (MvpNew), from the "+" on
/// Home and the Events tab: "New event", "Two ways to get it going.", and
/// two tiles side by side, Set a date and Poll the group. It rises and
/// leaves as every sheet does (Motion 10).
///
/// Completes with the way tapped, once the sheet has begun to leave, or
/// null when it was closed another way: its close button, the scrim, a
/// drag down or Android's back.
Future<NewEventWay?> showNewEventSheet(BuildContext context) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<NewEventWay>(
    context: context,
    title: strings.newEventSheetTitle,
    subtitle: strings.newEventSheetSubtitle,
    builder: (sheet) =>
        NewEventWays(onPicked: (way) => Navigator.of(sheet).pop(way)),
  );
}

/// The sheet's two tiles, two to a row (`AppTileGrid`), each on a row of
/// its own once a word wouldn't fit beside the other.
class NewEventWays extends StatelessWidget {
  const NewEventWays({super.key, required this.onPicked});

  final ValueChanged<NewEventWay> onPicked;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppTileGrid(
      tiles: [
        NewEventWayTile(
          icon: AppIcons.calendar,
          title: strings.newEventSheetSetADate,
          detail: strings.newEventSheetSetADateNote,
          onTap: () => onPicked(NewEventWay.setADate),
        ),
        NewEventWayTile(
          icon: AppIcons.poll,
          title: strings.newEventSheetPoll,
          detail: strings.newEventSheetPollNote,
          onTap: () => onPicked(NewEventWay.pollTheGroup),
        ),
      ],
    );
  }
}
