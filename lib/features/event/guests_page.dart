import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../nudge/nudge_providers.dart';
import '../nudge/nudge_slot.dart';
import 'guest_list.dart';
import 'guest_words.dart';

/// The guest list's one scroll (MvpGuests): "Who's coming" in `title-1`,
/// the counts under it in `footnote` and `text-muted`, then a list group
/// for each part that has anyone in it, in order: No reply yet, Going,
/// Maybe and Can't go, each headed in `overline` with its count, `space-4`
/// under the counts and `space-5` apart.
///
/// Each row is the person's face at `avatar-sm`, their name ("You" for
/// yours) and a line saying they host, the guests they bring, or how long
/// ago they were invited (`GuestWords.guestLine`). With [nudges], for the
/// host while the event is on, each No reply yet row but their own ends in
/// Nudge (`NudgeSlot`), as MvpGuests draws it; nothing else is tapped.
///
/// A cancelled event's reads "Who was coming", as its page does
/// (MvpEventCancelled), and leaves out when people were invited.
///
/// A group event with guests (Sprint 17, V2GuestList) keeps them apart:
/// "Going from The Usuals", then "Guests" with those going from its link,
/// and under the list "Guests see this event and nothing else from The
/// Usuals." Its host gets the link card on top ([top]), and with
/// [onRemove] each guest's row is tapped to remove them.
class GuestsPage extends StatelessWidget {
  const GuestsPage({
    super.key,
    required this.list,
    this.nudges,
    required this.onStale,
    this.title,
    this.top,
    this.onRemove,
  });

  /// What sits under the counts, over the parts: the host's link card
  /// (`GuestLinkCard`), or null.
  final Widget? top;

  /// Removes a guest, for the host: each row with a guest row's id is
  /// tapped for it. Null for everyone else.
  final void Function(GuestRow row)? onRemove;

  final GuestList list;

  /// The title in place of "Who's coming": a one-off's Guests tab reads
  /// "Guests" (V2OneOffGuests, Sprint 17).
  final String? title;

  /// What a Nudge here is about, or null when nobody may be nudged: a
  /// member's list, or a cancelled or past event's.
  final NudgeTopic? nudges;

  /// Reads the list again, when a nudge found it out of date.
  final VoidCallback onStale;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final cancelled = list.event.isCancelled;
    final topic = nudges;
    final group = list.withGuestsOf;
    int going(List<GuestRow> rows) =>
        rows.fold(rows.length, (sum, row) => sum + row.guests);
    final parts = [
      (strings.guestsNoReplySection(list.noReply.length), list.noReply, true),
      if (group == null)
        (strings.guestsGoingSection(list.goingCount), list.going, false)
      else ...[
        (
          strings.guestsGoingFromSection(group, going(list.going)),
          list.going,
          false,
        ),
        (
          strings.guestsLinkSection(going(list.linkGuests)),
          list.linkGuests,
          false,
        ),
      ],
      (strings.guestsMaybeSection(list.maybe.length), list.maybe, false),
      (strings.guestsCantGoSection(list.cantGo.length), list.cantGo, false),
    ].where((part) => part.$2.isNotEmpty).toList();
    final counts = strings.guestCounts(list);
    final remove = onRemove;
    final topPart = top;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space2,
                  AppSpacing.space1,
                  AppSpacing.space1,
                ),
                child: Semantics(
                  header: true,
                  child: OneWordFits(
                    cancelled
                        ? strings.eventWhoWasComing
                        : title ?? strings.guestsTitle,
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                ),
                child: TickIn(
                  value: counts,
                  child: Text(
                    counts,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              ),
              if (topPart != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: topPart,
                ),
              for (final (i, (heading, rows, unanswered)) in parts.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    top: i == 0 ? AppSpacing.space4 : AppSpacing.space5,
                  ),
                  child: AppListGroup(
                    label: heading,
                    children: [
                      for (final row in rows)
                        AppListRow(
                          key: ValueKey(row.member.id),
                          title: strings.guestName(row),
                          subtitle: strings.guestLine(row, readOnly: cancelled),
                          leading: AppAvatar(
                            name: row.member.firstName,
                            color: AvatarColor.forPerson(row.member.id),
                            photo: null,
                            personId: row.member.id,
                          ),
                          trailing:
                              topic == null ||
                                  !unanswered ||
                                  row.isYou ||
                                  row.guestId != null
                              ? null
                              : NudgeSlot(
                                  topic: topic,
                                  personId: row.member.id,
                                  name: row.member.firstName,
                                  onStale: onStale,
                                ),
                          onTap:
                              remove == null ||
                                  row.guestId == null ||
                                  row.isHost
                              ? null
                              : () => remove(row),
                          inPlaceOfChevron: const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              if (group != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    AppSpacing.space2,
                    AppSpacing.space1,
                    0,
                  ),
                  child: Text(
                    strings.guestsOnlyThisEvent(group),
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
