import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed.dart';
import 'calendar_feed_add_buttons.dart';
import 'calendar_feed_birthdays_row.dart';
import 'calendar_feed_foot.dart';
import 'calendar_feed_heading.dart';
import 'calendar_feed_link.dart';
import 'calendar_feed_link_row.dart';

/// Calendar feed once it has loaded (MvpCalFeed): the title and its line
/// (`CalendarFeedHeading`), the link row in its own group, `space-3` under
/// it the two Add buttons and Google's caption, then What's in it, `space-5`
/// down: Events, always in, and the Friends' birthdays switch. The foot's
/// caption, `space-3` under the group, ends in Make a new link.
class CalendarFeedView extends StatelessWidget {
  const CalendarFeedView({super.key, required this.feed});

  final CalendarFeed feed;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final link = CalendarFeedLink(feed.token);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CalendarFeedHeading(),
              AppListGroup(children: [CalendarFeedLinkRow(link: link)]),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: CalendarFeedAddButtons(link: link),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: AppListGroup(
                  label: strings.calendarFeedWhatsIn,
                  children: [
                    AppListRow(
                      kind: AppListRowKind.setting,
                      title: strings.calendarFeedEvents,
                      subtitle: strings.calendarFeedEventsDetail,
                      trailing: AppChip(
                        label: strings.calendarFeedAlways,
                        compact: true,
                      ),
                    ),
                    CalendarFeedBirthdaysRow(birthdays: feed.birthdays),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.space3),
                child: CalendarFeedFoot(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
