import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_place.dart';
import 'event_view.dart';

/// The lines under the event's title (MvpEvent), `space-2` apart and
/// `space-1` in from the sides: the day and time; where, the place's name
/// over its address; who is hosting; and the host's note in quotes.
///
/// Where shows only what the event has, and nothing with neither a place
/// nor an address; an address opens the maps chooser, with Directions at
/// the end (`EventPlace`). Hosting reads "You're
/// hosting" for the host and "Hosted by Jordan" for everyone else, and is
/// left out once the host has left the group. For the group plus guests
/// (Sprint 17) it goes on "· The Usuals + guests" (V2EventGuests).
///
/// The day line ticks when it changes (`TickIn`), as Motion 22 has it
/// take the day once a poll's host picks; a poll cancelled before its pick
/// has none ([when] null).
class EventDetails extends StatelessWidget {
  const EventDetails({super.key, required this.view, required this.when});

  final EventView view;

  /// The day and time line, "Sat, Nov 28 · 5 PM" (`EventWhenWords`), or
  /// "Day not set yet · 7 PM" for a poll; null for none.
  final String? when;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final event = view.event;
    final place = event.placeName;
    final address = event.address;
    final host = view.host;
    final note = event.note;
    final callout = AppTextStyles.callout.copyWith(color: c.text);
    final hostLine = view.hosting
        ? strings.eventYoureHosting
        : host == null
        ? null
        : strings.eventHostedBy(host.firstName);
    final guestsOf = view.withGuestsOf;
    // The group plus guests says so after the host (V2EventGuests).
    final hosting = hostLine == null || guestsOf == null
        ? hostLine
        : strings.eventHostLineWithGuests(
            hostLine,
            strings.whosItForGroupAndGuests(guestsOf),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          if (when case final day?)
            _Line(
              icon: AppIcons.calendar,
              child: TickIn(
                value: day,
                child: Text(day, style: callout),
              ),
            ),
          if (place != null || address != null)
            _Line(
              icon: AppIcons.place,
              topAligned: true,
              child: EventPlace(placeName: place, address: address),
            ),
          if (hosting != null)
            _Line(
              icon: AppIcons.person,
              child: Text(hosting, style: callout),
            ),
          if (note != null)
            Text(
              strings.eventNote(note),
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
        ],
      ),
    );
  }
}

/// One line of the details: its `text-muted` icon, then its words, `space-3`
/// apart; the icon centred on the words, or at their top with [topAligned],
/// as MvpEvent's place line has it.
class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.child,
    this.topAligned = false,
  });

  final AppIcons icon;
  final Widget child;
  final bool topAligned;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: topAligned
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: AppSpacing.space3,
      children: [
        // The boards draw these at 20; the nearest icon token is icon-sm.
        AppIcon(icon, size: AppSizes.iconSm, color: context.colors.textMuted),
        Expanded(child: child),
      ],
    );
  }
}
