import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_providers.dart';
import '../chat/chat_room.dart';
import 'crew_chat_card_frame.dart';
import 'crew_chat_card_words.dart';
import 'crew_chat_count.dart';
import 'crew_group.dart';
import 'live_crew_chat_card.dart';

/// The crew chat's card on the Crew tab (V2CrewChatCard, Chat piece 2),
/// under the group's card and above Birthdays: the plum tile with the
/// speech bubble; "Crew chat" in `body-strong`, the bell crossed out when
/// it is muted, and on the right when the last message came, in `caption`
/// `text-muted`; under it the last message on one line in `footnote`, who
/// sent it in `text` and its words in `text-muted` ("Jordan: Saturday
/// works for me."), and the coral count of new messages. With nothing yet
/// it reads "Say hi to The Usuals". Its shape is `CrewChatCardFrame`'s.
///
/// Tapping it opens the crew chat over the tab bar (Motion 10,
/// `AppRoutes.crewChatOn`), and when the chat closes the card reads again,
/// so what was read there is no longer counted.
///
/// It reads its own summary (`chatSummaryProvider`). While that loads its
/// line is a skeleton, after the quiet wait; if it can't load, the card
/// keeps its heading alone and still opens the chat. While it shows, the
/// crew chat is heard live (`liveCrewChatCardProvider`): a message landing
/// crossfades the last line in and pops the count (Motion 13 tile 6).
class CrewChatCard extends ConsumerWidget {
  const CrewChatCard({super.key, required this.group});

  final CrewGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final room = ChatRoom.group(group.id);
    final summary = ref.watch(chatSummaryProvider(room));
    final shown = summary.value;
    final last = shown?.last;
    final zone = ref.watch(phoneTimeZoneProvider);
    final twentyFourHour = MediaQuery.alwaysUse24HourFormatOf(context);
    final line = shown == null
        ? null
        : words.crewChatCardLine(
            last,
            groupName: group.name,
            viewerId: ref.watch(currentPersonProvider)?.id,
            nameOf: (personId) => group.member(personId)?.firstName,
            zone: zone,
            twentyFourHour: twentyFourHour,
          );
    final when = last == null
        ? null
        : words.crewChatCardWhen(
            last.sentAt,
            now: ref.watch(clockProvider).now(),
            zone: zone,
            twentyFourHour: twentyFourHour,
          );
    final muted = shown?.muted ?? false;
    final lineStyle = AppTextStyles.footnote.copyWith(color: c.textMuted);
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final Widget? shownLine = switch (line) {
      null => null,
      // "Say hi" and a grey line say where the chat stands, so they wrap
      // rather than be cut, as the event page's Chat card's do.
      (sender: null, :final text) => Text(
        text,
        key: ValueKey(last?.id),
        style: lineStyle,
      ),
      (:final sender?, :final text) => Text.rich(
        key: ValueKey(last?.id),
        TextSpan(
          children: [
            TextSpan(
              text: '$sender ',
              style: lineStyle.copyWith(color: c.text),
            ),
            TextSpan(text: text),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: lineStyle,
      ),
    };
    return WhileShown(
      listen: liveCrewChatCardProvider(group.id),
      child: CrewChatCardFrame(
        onTap: () => unawaited(_open(context)),
        tile: const _ChatTile(),
        heading: _Heading(muted: muted, when: when),
        line: Row(
          spacing: AppSpacing.space2,
          children: [
            Expanded(
              child: shown == null && !summary.hasError
                  ? QuietStart(
                      child: SkeletonText(
                        style: lineStyle,
                        widthFactor: ComponentAmounts.skeletonDetailWidths.last,
                      ),
                    )
                  : KeptSwitcher(
                      duration: fade.duration,
                      switchInCurve: fade.curve,
                      switchOutCurve: fade.curve,
                      layoutBuilder: _stacked,
                      child: shownLine,
                    ),
            ),
            CrewChatCount(count: shown?.unreadCount ?? 0),
          ],
        ),
      ),
    );
  }

  /// The line coming and the line going, over each other at the start.
  static Widget _stacked(Widget? current, List<Widget> previous) => Stack(
    alignment: AlignmentDirectional.centerStart,
    children: [...previous, ?current],
  );

  /// Opens the crew chat, and reads the card again once it closes.
  Future<void> _open(BuildContext context) async {
    final container = ProviderScope.containerOf(context, listen: false);
    await GoRouter.of(
      context,
    ).push<void>(AppRoutes.crewChatOn(AppRoutes.crew, group.id));
    container.invalidate(chatSummaryProvider(ChatRoom.group(group.id)));
  }
}

/// "Crew chat", the crossed-out bell while it is muted, and when the last
/// message came, on the right.
class _Heading extends StatelessWidget {
  const _Heading({required this.muted, required this.when});

  final bool muted;
  final String? when;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final at = when;
    // Side by side, the time on the right; at large text the time goes
    // under the heading rather than break it.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.space2,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.space2,
          children: [
            Semantics(
              header: true,
              child: Text(
                words.crewChatTitle,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
            ),
            if (muted)
              AppIcon(
                AppIcons.bellOff,
                color: c.textMuted,
                size: ComponentAmounts.chatNoticeIcon,
                semanticLabel: words.chatMuted,
              ),
          ],
        ),
        if (at != null)
          Text(at, style: AppTextStyles.caption.copyWith(color: c.textMuted)),
      ],
    );
  }
}

/// The plum tile with the speech bubble (V2CrewChatCard): `avatar-md`
/// square, `radius-md`, the bubble in `on-plum`.
class _ChatTile extends StatelessWidget {
  const _ChatTile();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.avatarMd,
          minHeight: AppSizes.avatarMd,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.plum,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AppIcon(
              AppIcons.chat,
              color: c.onPlum,
              size: CrewChatAmounts.cardIcon,
            ),
          ),
        ),
      ),
    );
  }
}
