import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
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
/// ago they were invited (`GuestWords.guestLine`). Nothing on it is
/// tapped: Nudge, the host's, comes in Sprint 6.
///
/// A cancelled event's reads "Who was coming", as its page does
/// (MvpEventCancelled), and leaves out when people were invited.
class GuestsPage extends StatelessWidget {
  const GuestsPage({super.key, required this.list});

  final GuestList list;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final cancelled = list.event.isCancelled;
    final parts = [
      (strings.guestsNoReplySection(list.noReply.length), list.noReply),
      (strings.guestsGoingSection(list.goingCount), list.going),
      (strings.guestsMaybeSection(list.maybe.length), list.maybe),
      (strings.guestsCantGoSection(list.cantGo.length), list.cantGo),
    ].where((part) => part.$2.isNotEmpty).toList();
    final counts = strings.guestCounts(list);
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
                    cancelled ? strings.eventWhoWasComing : strings.guestsTitle,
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
              for (final (i, (heading, rows)) in parts.indexed)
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
                            color: AvatarColor.forJoinOrder(
                              row.member.joinOrder,
                            ),
                            photo: null,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
