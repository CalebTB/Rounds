import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'inbox_row.dart';
import 'inbox_title.dart';

/// Notifications on its first load (Loading README, Skeleton): the title,
/// a section's heading, and a group of rows, each held as tall as a real
/// row can be: two lines of sentence, when it came, and Reply, which goes
/// under the words at the largest text.
///
/// The title is the real one: it is the same whatever loads. The rest
/// shows nothing for its first 300 ms. Screen readers hear "Loading
/// notifications" once. Its blocks pulse together (`SkeletonPulse`).
class InboxSkeleton extends StatelessWidget {
  const InboxSkeleton({super.key});

  /// About a screen of rows.
  static const _rows = 6;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const InboxTitle(),
              QuietStart(
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space1,
                      AppSpacing.space3,
                      AppSpacing.space1,
                      AppSpacing.space2,
                    ),
                    child: SkeletonText(
                      style: AppTextStyles.overline,
                      widthFactor: ComponentAmounts.skeletonDetailWidths.first,
                    ),
                  ),
                ),
              ),
              SkeletonList(
                rows: _rows,
                semanticLabel: strings.inboxLoadingLabel,
                holds: InboxRow(
                  picture: AppAvatar(
                    name: strings.inboxSomeone,
                    color: AvatarColor.forJoinOrder(0),
                  ),
                  sentence: (
                    before: strings.inboxEmptyMessage,
                    name: null,
                    after: '',
                  ),
                  when: strings.inboxYesterday,
                  action: strings.inboxReply,
                  onOpen: () {},
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
