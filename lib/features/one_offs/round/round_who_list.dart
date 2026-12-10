import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'round_crossfade.dart';
import 'round_join_word.dart';
import 'round_people.dart';

/// New group's content (V2RoundGroup): the [nameField], "Who's in · 6"
/// `space-5` under it, a row for each of [people], and the line under
/// them in `footnote` and `text-muted`. Once [started], the heading reads
/// "Members · 6", each row's word turns to Member or Invite sent (Motion
/// 28), and the line names who got the invite link.
class RoundWhoList extends StatelessWidget {
  const RoundWhoList({
    super.key,
    required this.nameField,
    required this.people,
    required this.eventTitle,
    required this.started,
  });

  final Widget nameField;
  final List<RoundPerson> people;
  final String eventTitle;
  final bool started;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final linked = [
      for (final one in people)
        if (one.join == RoundJoin.getsLink) one.name,
    ];
    final heading = started
        ? strings.roundGroupMembers(people.length)
        : strings.roundGroupWhosIn(people.length);
    final line = !started
        ? strings.roundGroupNote(eventTitle)
        : linked.isEmpty
        ? strings.roundGroupAllAdded
        : strings.roundGroupLinkSent(_names(strings, linked), linked.length);
    final footnote = AppTextStyles.footnote.copyWith(color: c.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        nameField,
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space5,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: Semantics(
            header: true,
            child: RoundCrossfade(
              value: heading,
              child: Text(
                heading.toUpperCase(),
                style: AppTextStyles.overline.copyWith(color: c.textMuted),
              ),
            ),
          ),
        ),
        AppListGroup(
          children: [
            for (final (i, one) in people.indexed)
              AppListRow(
                key: ValueKey(one.key),
                title: one.isYou ? strings.guestsYou : one.name,
                subtitle: one.join == RoundJoin.owner
                    ? strings.roundGroupOwner
                    : null,
                leading: AppAvatar(
                  name: one.name,
                  color: AvatarColor.forPerson(one.key),
                ),
                trailing: one.join == RoundJoin.owner
                    ? null
                    : RoundJoinWord(
                        order: i,
                        before: one.join == RoundJoin.hasRounds
                            ? strings.roundGroupHasRounds
                            : strings.roundGroupGetsLink,
                        after: !started
                            ? null
                            : one.join == RoundJoin.hasRounds
                            ? strings.roundGroupMember
                            : strings.roundGroupInviteSent,
                      ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space2,
            AppSpacing.space1,
            0,
          ),
          child: RoundCrossfade(
            value: line,
            child: Text(line, style: footnote),
          ),
        ),
      ],
    );
  }

  /// "Kai and Robin", "Kai, Robin and Sam".
  static String _names(AppLocalizations strings, List<String> names) {
    if (names.length == 1) return names.single;
    var start = names.first;
    for (final next in names.sublist(1, names.length - 1)) {
      start = strings.listNext(start, next);
    }
    return strings.listLast(start, names.last);
  }
}
