import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// "No plans yet" (MvpEventsEmpty): the Events tab with no upcoming event,
/// and Home once every event is over (Sprint 2, decision 9). The quiet
/// mark, the heading, "Start something and everyone in The Usuals gets the
/// invite." and Start an event, which [onStart] opens Create event from.
///
/// Centre it in the space under the title.
class NoPlansState extends StatelessWidget {
  const NoPlansState({
    super.key,
    required this.groupName,
    required this.onStart,
  });

  final String groupName;
  final VoidCallback onStart;

  /// No space above, `space-8` below and `space-6` at the sides
  /// (MvpEventsEmpty, `padding: 0 var(--space-6) var(--space-8)`).
  static const EdgeInsets padding = EdgeInsets.fromLTRB(
    AppSpacing.space6,
    0,
    AppSpacing.space6,
    AppSpacing.space8,
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return EmptyState(
      padding: padding,
      title: strings.eventsEmptyTitle,
      message: strings.eventsEmptyMessage(groupName),
      actionLabel: strings.eventsStartEvent,
      actionIcon: AppIcons.plus,
      onAction: onStart,
    );
  }
}
