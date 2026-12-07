import 'package:material_ui/material_ui.dart';

import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'inbox_item.dart';
import 'inbox_picture.dart';
import 'inbox_row.dart';
import 'inbox_title.dart';
import 'inbox_view.dart';
import 'inbox_words.dart';

/// Notifications' one scroll (MvpInbox): "Notifications" in `title-1`,
/// then a list group for each part that has rows, New and then Earlier,
/// each headed in `overline`, `space-3` under the title and `space-5`
/// apart. With no rows at all, "Nothing new" (MvpInboxEmpty).
///
/// A row that still waits on your answer carries Reply, or Vote for a date
/// poll you haven't voted on, and a balance nudge or a new cost carries
/// Pay while you still owe its person (MvpInbox). The first one down the
/// list is `coral`, as MvpInbox draws it, and the rest `fill`, since a
/// screen has one coral button at most (Button README, Tones). Pay is off
/// while [online] is false; its row still opens Settle up.
class InboxPage extends StatelessWidget {
  const InboxPage({
    super.key,
    required this.view,
    required this.crew,
    required this.now,
    required this.zone,
    required this.onOpen,
    this.online = true,
  });

  final InboxView view;
  final CrewGroup crew;

  /// The phone's time now, for when each row came.
  final DateTime now;
  final PhoneTimeZone zone;

  /// Opens what [item] is about.
  final void Function(InboxItem item) onOpen;

  /// Whether the phone is online: Pay is off while it isn't.
  final bool online;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (view.isEmpty) {
      return AppCenteredBody(
        header: const InboxTitle(),
        child: EmptyState(
          title: strings.inboxEmptyTitle,
          message: strings.inboxEmptyMessage,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space6,
            0,
            AppSpacing.space6,
            AppSpacing.space8,
          ),
        ),
      );
    }
    final twentyFourHour = MediaQuery.alwaysUse24HourFormatOf(context);
    var accentGiven = false;
    Widget row(InboxItem item, {required bool isNew}) {
      final waits = view.waitsOnYou(item);
      final accent = waits && !accentGiven;
      if (accent) accentGiven = true;
      return InboxRow(
        key: ValueKey(item.id),
        isNew: isNew,
        picture: InboxPicture(
          item: item,
          crew: crew,
          someone: strings.inboxSomeone,
        ),
        sentence: strings.inboxSentence(
          item,
          zone,
          twentyFourHour: twentyFourHour,
        ),
        when: strings.inboxMeta(
          item.groupName,
          strings.inboxWhenCame(
            item.createdAt,
            now: now,
            zone: zone,
            twentyFourHour: twentyFourHour,
          ),
        ),
        action: !waits
            ? null
            : switch (item.asks) {
                InboxAsk.poll => strings.inboxPollVote,
                InboxAsk.pay => strings.inboxPay,
                _ => strings.inboxReply,
              },
        actionEnabled: online || item.asks != InboxAsk.pay,
        actionTone: accent ? AppButtonTone.accent : AppButtonTone.secondary,
        onOpen: () => onOpen(item),
      );
    }

    final parts = [
      (strings.inboxSectionNew, view.fresh, true),
      (strings.inboxSectionEarlier, view.earlier, false),
    ].where((part) => part.$2.isNotEmpty).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const InboxTitle(),
              for (final (i, (heading, items, isNew)) in parts.indexed)
                Padding(
                  padding: EdgeInsets.only(
                    top: i == 0 ? AppSpacing.space3 : AppSpacing.space5,
                  ),
                  child: AppListGroup(
                    label: heading,
                    children: [
                      for (final item in items) row(item, isNew: isNew),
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
