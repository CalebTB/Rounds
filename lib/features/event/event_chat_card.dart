import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_card_words.dart';
import '../chat/chat_providers.dart';
import '../chat/chat_room.dart';
import '../crew/crew_providers.dart';
import 'event_tab.dart';
import 'live_chat_card.dart';

/// The Chat card on the event page (MvpEvent): "Chat" in `headline` with
/// the coral count of new messages beside it, the last message under it
/// in `footnote` and `text-muted` on one line ending in "…" ("Priya:
/// anyone doing green beans?"), and the chevron. The whole card opens the
/// event's chat over the tab bar (`AppRoutes.chatOn`) from the tab the
/// page is in, and when the chat closes the card reads again, so what was
/// read there is no longer counted.
///
/// Senders are named from the group's members, as the rest of the page
/// names them; your own message reads "You", and a grey line its own
/// words. With no messages it says "No messages yet", wrapping at a large
/// text size rather than cut.
///
/// It reads its own summary (`chatSummaryProvider`). While that loads its
/// line is a skeleton, after the quiet wait; if it can't load, the card
/// keeps its heading alone and still opens the chat, which has its own
/// loading and error states. It never stands in the page's way.
///
/// While it shows, the chat is heard live (`liveChatCardProvider`,
/// `WhileShown`): a new message updates the count and the last line with
/// no pull down. A re-read that fails keeps what showed.
class EventChatCard extends ConsumerWidget {
  const EventChatCard({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final summary = ref.watch(chatSummaryProvider(ChatRoom.event(eventId)));
    final groupId = ref.watch(currentGroupIdProvider);
    final crew = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value;
    final shown = summary.value;
    final line = shown == null
        ? null
        : strings.chatCardLine(
            shown.last,
            viewerId: ref.watch(currentPersonProvider)?.id,
            nameOf: (personId) => crew?.member(personId)?.firstName,
            zone: ref.watch(phoneTimeZoneProvider),
            twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
          );
    final unread = shown?.unreadCount ?? 0;
    final lineStyle = AppTextStyles.footnote.copyWith(color: c.textMuted);
    return WhileShown(
      listen: liveChatCardProvider(eventId),
      child: AppCard(
        kind: AppCardKind.section,
        onTap: () => _open(context),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: AppSpacing.space2,
                    runSpacing: AppSpacing.space1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          strings.chatCardTitle,
                          style: AppTextStyles.headline.copyWith(color: c.text),
                        ),
                      ),
                      if (unread > 0) _NewCount(count: unread),
                    ],
                  ),
                  // A message is cut to one line; "No messages yet" says
                  // where the chat stands, so it wraps rather than be cut.
                  if (line != null && shown?.last == null)
                    Text(line, style: lineStyle)
                  else if (line != null)
                    OneLineText(line, style: lineStyle)
                  else if (shown == null && !summary.hasError)
                    QuietStart(
                      child: SkeletonText(
                        style: lineStyle,
                        widthFactor: ComponentAmounts.skeletonDetailWidths.last,
                      ),
                    ),
                ],
              ),
            ),
            const AppRowChevron(),
          ],
        ),
      ),
    );
  }

  /// Opens the chat, and reads the card again once it closes.
  Future<void> _open(BuildContext context) async {
    final container = ProviderScope.containerOf(context, listen: false);
    await GoRouter.of(
      context,
    ).push<void>(AppRoutes.chatOn(EventTab.of(context).root, eventId));
    container.invalidate(chatSummaryProvider(ChatRoom.event(eventId)));
  }
}

/// The coral count of new messages beside the heading (MvpEvent: "3"):
/// `caption-strong` in `on-coral` on a `coral` pill at least `space-5`
/// each way. A screen reader hears "3 new".
class _NewCount extends StatelessWidget {
  const _NewCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: AppLocalizations.of(context).chatCardNewLabel(count),
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coral,
            borderRadius: BorderRadius.circular(AppRadii.radiusPill),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.space5,
              minHeight: AppSpacing.space5,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ComponentAmounts.chatCountInset,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  '$count',
                  style: AppTextStyles.captionStrong.copyWith(color: c.onCoral),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
